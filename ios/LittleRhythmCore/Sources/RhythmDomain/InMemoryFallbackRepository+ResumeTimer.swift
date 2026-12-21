import Foundation

extension InMemoryFallbackRepository {
    public func resumeRecentEventAsTimer(
        eventId: UUID,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) async throws -> ResumedTimerDraft {
        guard let event = events[eventId], !event.isDeleted else {
            throw StorageError.eventNotFound(eventId)
        }
        switch event.payload {
        case .feed(let details):
            return try resumeFeedInMemory(event: event, details: details, now: now, monotonic: monotonic)
        case .sleep(let details):
            return try resumeSleepInMemory(event: event, details: details, now: now, monotonic: monotonic)
        case .diaper, .tummyTime:
            throw TimerResumeError.eventNotResumable(eventId)
        }
    }

    public func setResumedTimerGapIncluded(
        kind: ResumedTimerKind,
        includeGap: Bool,
        now: Date,
        monotonic: MonotonicSample? = nil
    ) async throws -> ResumedTimerDraft {
        switch kind {
        case .feed:
            guard var draft = activeFeedDraft else { throw StorageError.noActiveFeedDraft }
            guard var meta = preferences.resumedFeedMeta, meta.draftId == draft.id else {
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
                activeFeedDraft = draft
                preferences.resumedFeedMeta = meta
            }
            return .feed(draft, meta)

        case .sleep:
            guard var draft = activeSleepDraft else { throw StorageError.noActiveSleepDraft }
            guard var meta = preferences.resumedSleepMeta, meta.draftId == draft.id else {
                throw TimerResumeError.noResumedTimerMeta(.sleep)
            }
            if meta.includeGap != includeGap {
                let targetStart =
                    includeGap
                    ? meta.originalStartedAtUtc
                    : meta.originalStartedAtUtc.addingTimeInterval(TimeInterval(meta.gapSeconds))
                draft.startedAtUtc = targetStart
                let anchor = ActiveSleepDraft.monotonicStartAnchor(for: targetStart, at: now, sample: monotonic)
                draft.bootSessionId = anchor.bootSessionId
                draft.startedMonotonicSeconds = anchor.startedMonotonicSeconds
                meta.includeGap = includeGap
                activeSleepDraft = draft
                preferences.resumedSleepMeta = meta
            }
            return .sleep(draft, meta)
        }
    }

    public func discardActiveFeedDraft(at now: Date) async throws -> BabyEvent? {
        let draft = activeFeedDraft
        activeFeedDraft = nil
        var restored: BabyEvent?
        if let draft, let meta = preferences.resumedFeedMeta, meta.draftId == draft.id,
            var original = events[meta.originalEventId]
        {
            original.deletedAtUtc = nil
            original.updatedAtUtc = now
            original.revision += 1
            events[original.id] = original
            restored = original
        }
        preferences.resumedFeedMeta = nil
        return restored
    }

    public func discardActiveSleepDraft(at now: Date) async throws -> BabyEvent? {
        let draft = activeSleepDraft
        activeSleepDraft = nil
        var restored: BabyEvent?
        if let draft, let meta = preferences.resumedSleepMeta, meta.draftId == draft.id,
            var original = events[meta.originalEventId]
        {
            original.deletedAtUtc = nil
            original.updatedAtUtc = now
            original.revision += 1
            events[original.id] = original
            restored = original
        }
        preferences.resumedSleepMeta = nil
        return restored
    }

    public func discardActiveSleepDraft(ifId draftId: UUID, at now: Date) async throws -> Bool {
        _ = now
        guard activeSleepDraft?.id == draftId else { return false }
        activeSleepDraft = nil
        return true
    }

    public func discardActiveFeedDraft(ifId draftId: UUID, at now: Date) async throws -> Bool {
        _ = now
        guard activeFeedDraft?.id == draftId else { return false }
        activeFeedDraft = nil
        return true
    }

    private func resumeFeedInMemory(
        event: BabyEvent,
        details: FeedDetails,
        now: Date,
        monotonic: MonotonicSample?
    ) throws -> ResumedTimerDraft {
        guard activeFeedDraft == nil else { throw StorageError.activeFeedAlreadyRunning }
        guard
            ResumableTimerResolver.isEligibleFeed(event, babyId: preferences.activeBabyId, activeFeed: nil, now: now),
            let endedAtUtc = details.endedAtUtc
        else { throw TimerResumeError.eventNotResumable(event.id) }

        let prevSide = previousBreastSide(excluding: event.id)
        let activeSide: BreastSide =
            details.breastSide == .right
            ? .right
            : (details.breastSide == .left ? .left : (OppositeBreastResolver.nextSide(after: prevSide) ?? .left))
        let gapSeconds = max(0, Int(now.timeIntervalSince(endedAtUtc).rounded(.down)))
        let anchor = ActiveFeedDraft.monotonicResumeAnchor(for: now, at: now, sample: monotonic)
        let draft = ActiveFeedDraft(
            id: UUID(), babyId: event.babyId, startedAtUtc: event.occurredAtUtc,
            enteredTimeZoneId: event.enteredTimeZoneId, enteredUtcOffsetSeconds: event.enteredUtcOffsetSeconds,
            activeSide: activeSide, isPaused: false, lastResumedAtUtc: now,
            leftAccumulatedSeconds: max(0, details.leftDurationSeconds ?? 0),
            rightAccumulatedSeconds: max(0, details.rightDurationSeconds ?? 0),
            createdAtUtc: now, bootSessionId: anchor.bootSessionId,
            lastResumedMonotonicSeconds: anchor.lastResumedMonotonicSeconds
        )
        var deleted = event
        deleted.deletedAtUtc = now
        deleted.updatedAtUtc = now
        deleted.revision += 1
        events[event.id] = deleted
        activeFeedDraft = draft
        let meta = ResumedTimerSessionMeta(
            draftId: draft.id, originalEventId: event.id, originalStartedAtUtc: event.occurredAtUtc,
            originalEndedAtUtc: endedAtUtc, gapSeconds: gapSeconds, includeGap: false,
            gapTargetSide: activeSide, originalNote: details.note
        )
        preferences.resumedFeedMeta = meta
        return .feed(draft, meta)
    }

    private func previousBreastSide(excluding eventId: UUID) -> BreastSide? {
        events.values
            .filter { !$0.isDeleted && $0.id != eventId && $0.kind == .feed }
            .sorted { $0.occurredAtUtc > $1.occurredAtUtc }
            .compactMap { candidate -> BreastSide? in
                guard case .feed(let feedDetails) = candidate.payload, feedDetails.method == .breast else { return nil }
                return feedDetails.breastSide
            }
            .first
    }

    private func resumeSleepInMemory(
        event: BabyEvent,
        details: SleepDetails,
        now: Date,
        monotonic: MonotonicSample?
    ) throws -> ResumedTimerDraft {
        guard activeSleepDraft == nil else { throw StorageError.activeSleepAlreadyRunning }
        guard
            ResumableTimerResolver.isEligibleSleep(event, babyId: preferences.activeBabyId, activeSleep: nil, now: now)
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
        var deleted = event
        deleted.deletedAtUtc = now
        deleted.updatedAtUtc = now
        deleted.revision += 1
        events[event.id] = deleted
        activeSleepDraft = draft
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
        preferences.resumedSleepMeta = meta
        return .sleep(draft, meta)
    }
}
