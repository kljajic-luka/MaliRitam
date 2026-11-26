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
                return try toggleFeedGapInTransactionSync(includeGap: includeGap, prefs: &prefs)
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
        try insertActiveFeedDraftSync(draft)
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
        try insertActiveSleepDraftSync(draft)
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
        prefs: inout UserPreferences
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
            try updateActiveFeedDraftSync(draft)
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
            try updateActiveSleepDraftSync(draft)
            prefs.resumedSleepMeta = meta
            try savePreferencesSync(prefs)
        }
        return .sleep(draft, meta)
    }

    private func softDeleteEventInTransactionSync(_ event: BabyEvent, at deletedAt: Date) throws {
        var deleted = event
        let baseRevision = deleted.revision
        deleted.deletedAtUtc = deletedAt
        deleted.updatedAtUtc = deletedAt
        deleted.revision = baseRevision + 1

        let query = """
            UPDATE events SET deleted_at_utc = ?, updated_at_utc = ?, revision = ?
            WHERE id = ? AND deleted_at_utc IS NULL;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindDouble(deletedAt.timeIntervalSince1970, at: 1, stmt: statement)
        try bindDouble(deletedAt.timeIntervalSince1970, at: 2, stmt: statement)
        try bindInt(deleted.revision, at: 3, stmt: statement)
        try bindText(deleted.id.uuidString, at: 4, stmt: statement)
        try stepDone(statement)
        guard try changesCount() == 1 else { throw StorageError.eventNotFound(deleted.id) }
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "event", entityId: deleted.id, baseRevision: baseRevision,
                opKind: .softDelete, payload: deleted, timestamp: deletedAt
            )
        )
    }

    private func restoreEventAsUpsertSync(id: UUID, at restoredAt: Date) throws -> BabyEvent? {
        guard var existing = try fetchEventSync(id: id, includeDeleted: true) else { return nil }
        if existing.deletedAtUtc == nil { return existing }
        let baseRevision = existing.revision
        existing.deletedAtUtc = nil
        existing.updatedAtUtc = restoredAt
        existing.revision = baseRevision + 1

        let query = "UPDATE events SET deleted_at_utc = NULL, updated_at_utc = ?, revision = ? WHERE id = ?;"
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindDouble(restoredAt.timeIntervalSince1970, at: 1, stmt: statement)
        try bindInt(existing.revision, at: 2, stmt: statement)
        try bindText(id.uuidString, at: 3, stmt: statement)
        try stepDone(statement)
        try maybeEnqueueOutbox(
            OutboxMutation(
                entityType: "event", entityId: existing.id, baseRevision: baseRevision,
                opKind: .upsert, payload: existing, timestamp: restoredAt
            )
        )
        return existing
    }

    private func fetchLatestBreastSideExcludingSync(eventId: UUID) throws -> BreastSide? {
        let query = """
            SELECT breast_side FROM events
            WHERE deleted_at_utc IS NULL AND id != ? AND kind = 'feed'
              AND feed_method = 'breast' AND breast_side IS NOT NULL
            ORDER BY occurred_at_utc DESC, id DESC LIMIT 1;
            """
        let statement = try prepare(query)
        defer { sqlite3_finalize(statement) }
        try bindText(eventId.uuidString, at: 1, stmt: statement)
        let nested: BreastSide?? = try fetchSingleRow(statement) { row in
            columnText(row, index: 0).flatMap(BreastSide.init(rawValue:))
        }
        return nested.flatMap { $0 }
    }
}
