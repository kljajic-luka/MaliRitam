import Foundation
import RhythmDomain

extension EventService {
    /// Atomically and idempotently replays all queued operations in `PendingIntentOps.jsonl`
    /// once Class A SQLite is accessible again, refreshing `WidgetProjectionStore` when mutations apply.
    @discardableResult
    public func replayPendingIntentSpool() async throws -> Int {
        guard let intentSpool else { return 0 }
        let readResult = try await intentSpool.readPending()
        if readResult.operations.isEmpty && readResult.malformedLineCount == 0 {
            return 0
        }

        var processedIds = Set<UUID>()
        var appliedCount = 0

        for op in readResult.operations {
            do {
                let didMutate = try await applyPendingIntentOpIfNeeded(op)
                processedIds.insert(op.id)
                if didMutate {
                    appliedCount += 1
                }
            } catch {
                if PendingIntentDispatcher.isDatabaseLockOrAccessError(error) {
                    if !processedIds.isEmpty {
                        try? await intentSpool.acknowledge(processedIds: processedIds, dropMalformedLines: false)
                    }
                    throw error
                }
                processedIds.insert(op.id)
            }
        }

        try await intentSpool.acknowledge(processedIds: processedIds, dropMalformedLines: true)
        if appliedCount > 0 {
            try? await syncWidgetProjection()
        }
        return appliedCount
    }

    private func applyPendingIntentOpIfNeeded(_ op: PendingIntentOp) async throws -> Bool {
        if try await repository.hasAppliedIntentOp(id: op.id) {
            return false
        }
        if try await repository.fetchEvent(id: op.id, includeDeleted: true) != nil {
            try await repository.markIntentOpApplied(id: op.id, at: clock.now)
            return false
        }

        let didMutate = try await executeReplayedOp(op)
        try await repository.markIntentOpApplied(id: op.id, at: clock.now)
        return didMutate
    }

    private func executeReplayedOp(_ op: PendingIntentOp) async throws -> Bool {
        switch op.kind {
        case .stopSleep:
            return try await replayStopSleep(op)
        case .switchBreastSide:
            return try await replaySwitchBreastSide(op)
        case .togglePauseFeed:
            return try await replayTogglePauseFeed(op)
        case .stopFeed:
            return try await replayStopFeed(op)
        case .startSleep:
            return try await replayStartSleep(op)
        case .startFeed:
            return try await replayStartFeed(op)
        case .logFeed:
            return try await replayLogFeed(op)
        case .logDiaper:
            return try await replayLogDiaper(op)
        }
    }

    private func replayStopSleep(_ op: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveSleepDraft() else {
            return false
        }
        let interval = draft.resolvedCommitInterval(
            at: op.queuedAtUtc,
            explicitEndedAtUtc: nil,
            monotonic: op.monotonicSample
        )
        let safeEnd = max(interval.endedAtUtc, interval.startedAtUtc.addingTimeInterval(1))
        let validationNow = max(clock.now, safeEnd)
        try validator.validateNewEvent(
            occurredAtUtc: interval.startedAtUtc,
            enteredTimeZoneId: draft.enteredTimeZoneId,
            payload: .sleep(SleepDetails(endedAtUtc: safeEnd, tags: draft.tags, note: nil)),
            now: validationNow
        )
        _ = try await repository.commitActiveSleep(
            occurredAtUtc: interval.startedAtUtc,
            endedAtUtc: safeEnd,
            newEventId: op.id,
            now: op.queuedAtUtc
        )
        return true
    }

    private func replaySwitchBreastSide(_ op: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            return false
        }
        let nextSide: BreastSide = op.breastSide ?? ((draft.activeSide == .right) ? .left : .right)
        let updated = draft.switchingSide(to: nextSide, at: op.queuedAtUtc, monotonic: op.monotonicSample)
        try await repository.updateActiveFeedDraft(updated)
        return true
    }

    private func replayTogglePauseFeed(_ op: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            return false
        }
        let updated =
            draft.isPaused
            ? draft.resuming(at: op.queuedAtUtc, monotonic: op.monotonicSample)
            : draft.pausing(at: op.queuedAtUtc, monotonic: op.monotonicSample)
        try await repository.updateActiveFeedDraft(updated)
        return true
    }

    private func replayStopFeed(_ op: PendingIntentOp) async throws -> Bool {
        guard let draft = try await repository.fetchActiveFeedDraft() else {
            return false
        }
        let settled = draft.pausing(at: op.queuedAtUtc, monotonic: op.monotonicSample)
        let counts = settled.elapsedSeconds(at: op.queuedAtUtc, monotonic: op.monotonicSample)
        let bounds = draft.resolvedCommitBounds(at: op.queuedAtUtc, totalDurationSeconds: counts.total)
        let details = FeedDetails(
            method: .breast,
            breastSide: settled.resolvedBreastSide(),
            leftDurationSeconds: counts.left,
            rightDurationSeconds: counts.right,
            endedAtUtc: bounds.endedAtUtc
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
            newEventId: op.id,
            now: op.queuedAtUtc
        )
        return true
    }

    private func replayStartSleep(_ op: PendingIntentOp) async throws -> Bool {
        guard try await repository.fetchActiveSleepDraft() == nil else {
            return false
        }
        let prefs = try await repository.loadPreferences()
        let tz = resolvedTimeZone(for: op.enteredTimeZoneId)
        let anchor = ActiveSleepDraft.monotonicStartAnchor(
            for: op.queuedAtUtc,
            at: op.queuedAtUtc,
            sample: op.monotonicSample
        )
        let draft = ActiveSleepDraft(
            id: op.id,
            babyId: prefs.activeBabyId,
            startedAtUtc: op.queuedAtUtc,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: op.queuedAtUtc),
            tags: [],
            createdAtUtc: op.queuedAtUtc,
            bootSessionId: anchor.bootSessionId,
            startedMonotonicSeconds: anchor.startedMonotonicSeconds
        )
        try await repository.saveActiveSleepDraft(draft)
        return true
    }

    private func replayStartFeed(_ op: PendingIntentOp) async throws -> Bool {
        guard try await repository.fetchActiveFeedDraft() == nil else {
            return false
        }
        let prefs = try await repository.loadPreferences()
        let tz = resolvedTimeZone(for: op.enteredTimeZoneId)
        let side: BreastSide = (op.breastSide == .right) ? .right : .left
        let anchor = ActiveFeedDraft.monotonicResumeAnchor(
            for: op.queuedAtUtc,
            at: op.queuedAtUtc,
            sample: op.monotonicSample
        )
        let draft = ActiveFeedDraft(
            id: op.id,
            babyId: prefs.activeBabyId,
            startedAtUtc: op.queuedAtUtc,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: op.queuedAtUtc),
            activeSide: side,
            isPaused: false,
            lastResumedAtUtc: op.queuedAtUtc,
            leftAccumulatedSeconds: 0,
            rightAccumulatedSeconds: 0,
            createdAtUtc: op.queuedAtUtc,
            bootSessionId: anchor.bootSessionId,
            lastResumedMonotonicSeconds: anchor.lastResumedMonotonicSeconds
        )
        try await repository.saveActiveFeedDraft(draft)
        return true
    }

    private func replayLogFeed(_ op: PendingIntentOp) async throws -> Bool {
        try await replayPointObservation(
            op: op,
            payload: .feed(FeedDetails(method: op.feedMethod))
        )
    }

    private func replayLogDiaper(_ op: PendingIntentOp) async throws -> Bool {
        try await replayPointObservation(
            op: op,
            payload: .diaper(DiaperDetails(diaperType: op.diaperType))
        )
    }

    private func replayPointObservation(
        op: PendingIntentOp,
        payload: EventPayload
    ) async throws -> Bool {
        let prefs = try await repository.loadPreferences()
        let tz = resolvedTimeZone(for: op.enteredTimeZoneId)
        try validator.validateNewEvent(
            occurredAtUtc: op.queuedAtUtc,
            enteredTimeZoneId: tz.identifier,
            payload: payload,
            now: max(clock.now, op.queuedAtUtc)
        )
        let event = BabyEvent(
            id: op.id,
            babyId: prefs.activeBabyId,
            occurredAtUtc: op.queuedAtUtc,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: op.queuedAtUtc),
            payload: payload,
            createdAtUtc: op.queuedAtUtc,
            updatedAtUtc: op.queuedAtUtc,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: prefs.installDeviceId,
            legacySourceId: nil
        )
        try await repository.saveNewEvent(event)
        return true
    }

    private func resolvedTimeZone(for identifier: String) -> TimeZone {
        TimeZone(identifier: identifier) ?? clock.timeZone
    }
}
