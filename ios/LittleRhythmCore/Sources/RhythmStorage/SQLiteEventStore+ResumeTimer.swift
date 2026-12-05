import Foundation
import RhythmDomain

#if canImport(SQLite3)
import SQLite3
#else
import CSQLite
#endif

extension SQLiteEventStore {
    public func resumeRecentEventAsTimer(
        eventId: UUID,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) async throws -> ResumedTimerDraft {
        let result = try withTransaction { () -> ResumedTimerDraft in
            guard let event = try fetchEventSync(id: eventId, includeDeleted: false) else {
                throw StorageError.eventNotFound(eventId)
            }
            var prefs = try loadPreferencesSync()
            switch event.payload {
            case .feed(let details):
                return try resumeFeedInTransactionSync(
                    event: event, details: details, prefs: &prefs, now: now, monotonic: monotonic
                )
            case .sleep(let details):
                return try resumeSleepInTransactionSync(
                    event: event, details: details, prefs: &prefs, now: now, monotonic: monotonic
                )
            case .diaper, .tummyTime:
                throw TimerResumeError.eventNotResumable(eventId)
            }
        }
        try reapplySidecarSecurityIfFileBacked()
        return result
    }

    public func setResumedTimerGapIncluded(
        kind: ResumedTimerKind,
        includeGap: Bool,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) async throws -> ResumedTimerDraft {
        let result = try withTransaction { () -> ResumedTimerDraft in
            var prefs = try loadPreferencesSync()
            switch kind {
            case .feed:
                return try toggleFeedGapInTransactionSync(includeGap: includeGap, prefs: &prefs, now: now)
            case .sleep:
                return try toggleSleepGapInTransactionSync(
                    includeGap: includeGap, prefs: &prefs, now: now, monotonic: monotonic
                )
            }
        }
        try reapplySidecarSecurityIfFileBacked()
        return result
    }

    public func discardActiveFeedDraft(at now: Date) async throws -> BabyEvent? {
        let restored = try withTransaction { () -> BabyEvent? in
            let draft = try fetchActiveFeedDraftSync()
            var prefs = try loadPreferencesSync()
            try executeRaw("DELETE FROM active_feed_draft WHERE singleton_id = 1;")
            if let draft {
                try enqueueClearedFeedDraftOutboxSync(draft: draft, at: now)
            }

            var restoredEvent: BabyEvent?
            if let draft, let meta = prefs.resumedFeedMeta, meta.draftId == draft.id {
                restoredEvent = try restoreEventAsUpsertSync(id: meta.originalEventId, at: now)
            }
            if prefs.resumedFeedMeta != nil {
                prefs.resumedFeedMeta = nil
                try savePreferencesSync(prefs)
            }
            return restoredEvent
        }
        try reapplySidecarSecurityIfFileBacked()
        return restored
    }

    public func discardActiveSleepDraft(at now: Date) async throws -> BabyEvent? {
        let restored = try withTransaction { () -> BabyEvent? in
            let draft = try fetchActiveSleepDraftSync()
            var prefs = try loadPreferencesSync()
            try executeRaw("DELETE FROM active_sleep_draft WHERE singleton_id = 1;")
            if let draft {
                try enqueueClearedSleepDraftOutboxSync(draft: draft, at: now)
            }

            var restoredEvent: BabyEvent?
            if let draft, let meta = prefs.resumedSleepMeta, meta.draftId == draft.id {
                restoredEvent = try restoreEventAsUpsertSync(id: meta.originalEventId, at: now)
            }
            if prefs.resumedSleepMeta != nil {
                prefs.resumedSleepMeta = nil
                try savePreferencesSync(prefs)
            }
            return restoredEvent
        }
        try reapplySidecarSecurityIfFileBacked()
        return restored
    }

    // MARK: - Private Transactional Helpers

    private func resumeFeedInTransactionSync(
        event: BabyEvent,
        details: FeedDetails,
        prefs: inout UserPreferences,
        now: Date,
        monotonic: MonotonicSample?
    ) throws -> ResumedTimerDraft {
        guard try fetchActiveFeedDraftSync() == nil else { throw StorageError.activeFeedAlreadyRunning }
        guard
            ResumableTimerResolver.isEligibleFeed(event, babyId: prefs.activeBabyId, activeFeed: nil, now: now),
            let endedAtUtc = details.endedAtUtc
        else { throw TimerResumeError.eventNotResumable(event.id) }

        let previousSide = try fetchLatestBreastSideExcludingSync(eventId: event.id)
        let activeSide: BreastSide =
            details.breastSide == .right
            ? .right
            : (details.breastSide == .left ? .left : (OppositeBreastResolver.nextSide(after: previousSide) ?? .left))
        let gapSeconds = max(0, Int(now.timeIntervalSince(endedAtUtc).rounded(.down)))
        let anchor = ActiveFeedDraft.monotonicResumeAnchor(for: now, at: now, sample: monotonic)
        let draft = ActiveFeedDraft(
            id: UUID(),
            babyId: event.babyId,
            startedAtUtc: event.occurredAtUtc,
            enteredTimeZoneId: event.enteredTimeZoneId,
            enteredUtcOffsetSeconds: event.enteredUtcOffsetSeconds,
            activeSide: activeSide,
            isPaused: false,
            lastResumedAtUtc: now,
            leftAccumulatedSeconds: max(0, details.leftDurationSeconds ?? 0),
            rightAccumulatedSeconds: max(0, details.rightDurationSeconds ?? 0),
            createdAtUtc: now,
            bootSessionId: anchor.bootSessionId,
            lastResumedMonotonicSeconds: anchor.lastResumedMonotonicSeconds
        )
        try softDeleteEventInTransactionSync(event, at: now)
        try insertActiveFeedDraftSync(draft, enqueueOutbox: true, at: now)
        let meta = ResumedTimerSessionMeta(
            draftId: draft.id,
            originalEventId: event.id,
            originalStartedAtUtc: event.occurredAtUtc,
            originalEndedAtUtc: endedAtUtc,
            gapSeconds: gapSeconds,
            includeGap: false,
            gapTargetSide: activeSide,
            originalNote: details.note
        )
        prefs.resumedFeedMeta = meta
        try savePreferencesSync(prefs)
        return .feed(draft, meta)
    }

    private func resumeSleepInTransactionSync(
        event: BabyEvent,
        details: SleepDetails,
        prefs: inout UserPreferences,
        now: Date,
        monotonic: MonotonicSample?
    ) throws -> ResumedTimerDraft {
        guard try fetchActiveSleepDraftSync() == nil else { throw StorageError.activeSleepAlreadyRunning }
        guard
            ResumableTimerResolver.isEligibleSleep(event, babyId: prefs.activeBabyId, activeSleep: nil, now: now)
        else { throw TimerResumeError.eventNotResumable(event.id) }

        let gapSeconds = max(0, Int(now.timeIntervalSince(details.endedAtUtc).rounded(.down)))
        let anchor = ActiveSleepDraft.monotonicStartAnchor(for: event.occurredAtUtc, at: now, sample: monotonic)
        let draft = ActiveSleepDraft(
            id: UUID(),
            babyId: event.babyId,
            startedAtUtc: event.occurredAtUtc,
            enteredTimeZoneId: event.enteredTimeZoneId,
            enteredUtcOffsetSeconds: event.enteredUtcOffsetSeconds,
            tags: details.tags,
            createdAtUtc: now,
            bootSessionId: anchor.bootSessionId,
            startedMonotonicSeconds: anchor.startedMonotonicSeconds
        )
        try softDeleteEventInTransactionSync(event, at: now)
        try insertActiveSleepDraftSync(draft, enqueueOutbox: true, at: now)
        let meta = ResumedTimerSessionMeta(
            draftId: draft.id,
            originalEventId: event.id,
            originalStartedAtUtc: event.occurredAtUtc,
            originalEndedAtUtc: details.endedAtUtc,
            gapSeconds: gapSeconds,
            includeGap: true,
            gapTargetSide: nil,
            originalNote: details.note
        )
        prefs.resumedSleepMeta = meta
        try savePreferencesSync(prefs)
        return .sleep(draft, meta)
    }

    private func toggleFeedGapInTransactionSync(
        includeGap: Bool,
        prefs: inout UserPreferences,
        now: Date
    ) throws -> ResumedTimerDraft {
        guard var draft = try fetchActiveFeedDraftSync() else { throw StorageError.noActiveFeedDraft }
        guard var meta = prefs.resumedFeedMeta, meta.draftId == draft.id else {
            throw TimerResumeError.noResumedTimerMeta(.feed)
        }
        if meta.includeGap != includeGap {
            let targetSide = meta.gapTargetSide ?? draft.activeSide
            let delta = includeGap ? meta.gapSeconds : -meta.gapSeconds
            if targetSide == .right {
                draft.rightAccumulatedSeconds = max(0, draft.rightAccumulatedSeconds + delta)
            } else {
                draft.leftAccumulatedSeconds = max(0, draft.leftAccumulatedSeconds + delta)
            }
            meta.includeGap = includeGap
            try updateActiveFeedDraftSync(draft, enqueueOutbox: true, at: now)
            prefs.resumedFeedMeta = meta
            try savePreferencesSync(prefs)
        }
        return .feed(draft, meta)
    }

    private func toggleSleepGapInTransactionSync(
        includeGap: Bool,
        prefs: inout UserPreferences,
        now: Date,
        monotonic: MonotonicSample?
    ) throws -> ResumedTimerDraft {
        guard var draft = try fetchActiveSleepDraftSync() else { throw StorageError.noActiveSleepDraft }
        guard var meta = prefs.resumedSleepMeta, meta.draftId == draft.id else {
            throw TimerResumeError.noResumedTimerMeta(.sleep)
        }
        if meta.includeGap != includeGap {
            let targetStart =
                includeGap
                ? meta.originalStartedAtUtc
                : meta.originalStartedAtUtc.addingTimeInterval(TimeInterval(meta.gapSeconds))
            draft.startedAtUtc = targetStart
            if let timeZone = TimeZone(identifier: draft.enteredTimeZoneId) {
                draft.enteredUtcOffsetSeconds = timeZone.secondsFromGMT(for: targetStart)
            }
            let anchor = ActiveSleepDraft.monotonicStartAnchor(for: targetStart, at: now, sample: monotonic)
            draft.bootSessionId = anchor.bootSessionId
            draft.startedMonotonicSeconds = anchor.startedMonotonicSeconds
            meta.includeGap = includeGap
            try updateActiveSleepDraftSync(draft, enqueueOutbox: true, at: now)
            prefs.resumedSleepMeta = meta
            try savePreferencesSync(prefs)
        }
        return .sleep(draft, meta)
    }
}
