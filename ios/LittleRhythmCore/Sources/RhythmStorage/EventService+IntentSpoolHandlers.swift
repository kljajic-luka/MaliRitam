import Foundation
import RhythmDomain

extension EventService {
    func replayStopSleep(_ operation: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveSleepDraft() else {
            return false
        }
        let interval = draft.resolvedCommitInterval(
            at: operation.queuedAtUtc,
            explicitEndedAtUtc: nil,
            monotonic: operation.monotonicSample
        )
        let safeEnd = max(interval.endedAtUtc, interval.startedAtUtc.addingTimeInterval(1))
        let validationNow = max(clock.now, safeEnd)
        var prefs = try await repository.loadPreferences()
        let matchingMeta = (prefs.resumedSleepMeta?.draftId == draft.id) ? prefs.resumedSleepMeta : nil
        let preservedNote = ResumedTimerSessionMeta.mergeNotes(
            originalNote: matchingMeta?.originalNote,
            newNote: nil
        )
        try validator.validateNewEvent(
            occurredAtUtc: interval.startedAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            payload: .sleep(SleepDetails(endedAtUtc: safeEnd, tags: draft.tags, note: preservedNote)),
            now: validationNow
        )
        var saved = try await repository.commitActiveSleep(
            occurredAtUtc: interval.startedAtUtc,
            endedAtUtc: safeEnd,
            newEventId: operation.id,
            now: operation.queuedAtUtc
        )
        if let preservedNote, case .sleep(var details) = saved.payload {
            details.note = preservedNote
            saved.payload = .sleep(details)
            _ = try await repository.updateEvent(saved)
        }
        if prefs.resumedSleepMeta != nil {
            prefs.resumedSleepMeta = nil
            try await repository.savePreferences(prefs)
        }
        let durationSeconds = max(0, Int(safeEnd.timeIntervalSince(interval.startedAtUtc).rounded()))
        CoreDiagnosticsLog.sleepTimerStopped(durationSeconds: durationSeconds, fromSpoolReplay: true)
        return true
    }

    func replaySwitchBreastSide(_ operation: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            return false
        }
        let nextSide: BreastSide = operation.breastSide ?? ((draft.activeSide == .right) ? .left : .right)
        let updated = draft.switchingSide(
            to: nextSide,
            at: operation.queuedAtUtc,
            monotonic: operation.monotonicSample
        )
        try await repository.updateActiveFeedDraft(updated)
        return true
    }

    func replayTogglePauseFeed(_ operation: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            return false
        }
        let updated =
            draft.isPaused
            ? draft.resuming(at: operation.queuedAtUtc, monotonic: operation.monotonicSample)
            : draft.pausing(at: operation.queuedAtUtc, monotonic: operation.monotonicSample)
        try await repository.updateActiveFeedDraft(updated)
        return true
    }

    func replayStopFeed(_ operation: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            return false
        }
        let settled = draft.pausing(at: operation.queuedAtUtc, monotonic: operation.monotonicSample)
        let counts = settled.elapsedSeconds(at: operation.queuedAtUtc, monotonic: operation.monotonicSample)
        let bounds = draft.resolvedCommitBounds(at: operation.queuedAtUtc, totalDurationSeconds: counts.total)
        var prefs = try await repository.loadPreferences()
        let matchingMeta = (prefs.resumedFeedMeta?.draftId == draft.id) ? prefs.resumedFeedMeta : nil
        let preservedNote = ResumedTimerSessionMeta.mergeNotes(
            originalNote: matchingMeta?.originalNote,
            newNote: nil
        )
        let details = FeedDetails(
            method: .breast,
            breastSide: settled.resolvedBreastSide(),
            leftDurationSeconds: counts.left,
            rightDurationSeconds: counts.right,
            endedAtUtc: bounds.endedAtUtc,
            note: preservedNote
        )
        let validationNow = max(clock.now, bounds.endedAtUtc)
        try validator.validateNewEvent(
            occurredAtUtc: bounds.occurredAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            payload: .feed(details),
            now: validationNow
        )
        _ = try await repository.commitActiveFeed(
            details: details,
            occurredAtUtc: bounds.occurredAtUtc,
            newEventId: operation.id,
            now: operation.queuedAtUtc
        )
        if prefs.resumedFeedMeta != nil {
            prefs.resumedFeedMeta = nil
            try await repository.savePreferences(prefs)
        }
        CoreDiagnosticsLog.feedTimerStopped(durationSeconds: counts.total, fromSpoolReplay: true)
        return true
    }

    func replayStartSleep(_ operation: PendingIntentOp) async throws -> Bool {
        guard try await repository.fetchActiveSleepDraft() == nil else {
            return false
        }
        let prefs = try await repository.loadPreferences()
        let timeZone = resolvedTimeZone(for: operation.enteredTimeZoneId)
        let anchor = ActiveSleepDraft.monotonicStartAnchor(
            for: operation.queuedAtUtc,
            at: operation.queuedAtUtc,
            sample: operation.monotonicSample
        )
        let draft = ActiveSleepDraft(
            id: operation.id,
            babyId: prefs.activeBabyId,
            startedAtUtc: operation.queuedAtUtc,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: operation.queuedAtUtc),
            tags: [],
            createdAtUtc: operation.queuedAtUtc,
            bootSessionId: anchor.bootSessionId,
            startedMonotonicSeconds: anchor.startedMonotonicSeconds
        )
        try await repository.saveActiveSleepDraft(draft)
        return true
    }

    func replayStartFeed(_ operation: PendingIntentOp) async throws -> Bool {
        guard try await repository.fetchActiveFeedDraft() == nil else {
            return false
        }
        let prefs = try await repository.loadPreferences()
        let timeZone = resolvedTimeZone(for: operation.enteredTimeZoneId)
        let side: BreastSide = (operation.breastSide == .right) ? .right : .left
        let anchor = ActiveFeedDraft.monotonicResumeAnchor(
            for: operation.queuedAtUtc,
            at: operation.queuedAtUtc,
            sample: operation.monotonicSample
        )
        let draft = ActiveFeedDraft(
            id: operation.id,
            babyId: prefs.activeBabyId,
            startedAtUtc: operation.queuedAtUtc,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: operation.queuedAtUtc),
            activeSide: side,
            isPaused: false,
            lastResumedAtUtc: operation.queuedAtUtc,
            leftAccumulatedSeconds: 0,
            rightAccumulatedSeconds: 0,
            createdAtUtc: operation.queuedAtUtc,
            bootSessionId: anchor.bootSessionId,
            lastResumedMonotonicSeconds: anchor.lastResumedMonotonicSeconds
        )
        try await repository.saveActiveFeedDraft(draft)
        return true
    }

    func replayLogFeed(_ operation: PendingIntentOp) async throws -> Bool {
        try await replayPointObservation(
            operation: operation,
            payload: .feed(FeedDetails(method: operation.feedMethod))
        )
    }

    func replayLogDiaper(_ operation: PendingIntentOp) async throws -> Bool {
        try await replayPointObservation(
            operation: operation,
            payload: .diaper(DiaperDetails(diaperType: operation.diaperType))
        )
    }

    private func replayPointObservation(
        operation: PendingIntentOp,
        payload: EventPayload
    ) async throws -> Bool {
        let prefs = try await repository.loadPreferences()
        let timeZone = resolvedTimeZone(for: operation.enteredTimeZoneId)
        try validator.validateNewEvent(
            occurredAtUtc: operation.queuedAtUtc,
            enteredTimeZoneId: timeZone.identifier,
            payload: payload,
            now: max(clock.now, operation.queuedAtUtc)
        )
        let event = BabyEvent(
            id: operation.id,
            babyId: prefs.activeBabyId,
            occurredAtUtc: operation.queuedAtUtc,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: operation.queuedAtUtc),
            payload: payload,
            createdAtUtc: operation.queuedAtUtc,
            updatedAtUtc: operation.queuedAtUtc,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: prefs.installDeviceId,
            legacySourceId: nil
        )
        try await repository.saveNewEvent(event)
        return true
    }
}
