import Foundation

extension ActiveSleepDraft {
    /// True when the provided monotonic sample belongs to the same device boot session and
    /// is at or after the persisted monotonic start anchor.
    public func hasValidMonotonicAnchor(for sample: MonotonicSample?) -> Bool {
        guard let sample,
            let bootSessionId,
            let startedMonotonicSeconds,
            !bootSessionId.isEmpty,
            bootSessionId == sample.bootSessionId,
            startedMonotonicSeconds.isFinite,
            sample.continuousSeconds.isFinite,
            sample.continuousSeconds >= startedMonotonicSeconds
        else {
            return false
        }
        return true
    }

    /// Computes a sleep-safe monotonic start anchor relative to `now` when `startedAtUtc <= now`.
    /// If `startedAtUtc` is in the future (within skew) or no monotonic sample is available,
    /// returns `(nil, nil)` so calculations fall back cleanly to wall-clock `startedAtUtc`.
    public static func monotonicStartAnchor(
        for startedAtUtc: Date,
        at now: Date,
        sample: MonotonicSample?
    ) -> (bootSessionId: String?, startedMonotonicSeconds: Double?) {
        guard let sample,
            !sample.bootSessionId.isEmpty,
            sample.continuousSeconds.isFinite,
            startedAtUtc <= now
        else {
            return (nil, nil)
        }
        let backdatedOffset = now.timeIntervalSince(startedAtUtc)
        let anchorSeconds = sample.continuousSeconds - backdatedOffset
        guard anchorSeconds.isFinite else {
            return (nil, nil)
        }
        return (sample.bootSessionId, anchorSeconds)
    }

    /// Sleep-safe elapsed duration in seconds. Uses monotonic uptime when in the same boot session,
    /// falling back cleanly to wall-clock `startedAtUtc` after device reboots or for legacy drafts.
    public func elapsedSeconds(
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> TimeInterval {
        if hasValidMonotonicAnchor(for: sample),
            let sample,
            let startedMonotonicSeconds
        {
            return max(0, sample.continuousSeconds - startedMonotonicSeconds)
        }
        return max(0, now.timeIntervalSince(startedAtUtc))
    }

    /// True only when monotonic tracking is unavailable (e.g. post-reboot or legacy draft)
    /// and the wall clock moved earlier than the recorded start instant.
    public func hasClockRollback(
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> Bool {
        if hasValidMonotonicAnchor(for: sample) {
            return false
        }
        return now < startedAtUtc
    }

    /// True once the timer has remained open beyond the neutral review threshold.
    public func isLongRunning(
        at now: Date,
        thresholdHours: Double = 8.0,
        monotonic sample: MonotonicSample? = nil
    ) -> Bool {
        elapsedSeconds(at: now, monotonic: sample) >= thresholdHours * 3600.0
    }

    /// Resolves `(startedAtUtc, endedAtUtc)` for committing a completed sleep event.
    ///
    /// When the parent stops live (`explicitEndedAtUtc == nil`) and a valid same-boot monotonic
    /// anchor exists, preserves the exact monotonic elapsed duration even across forward or
    /// backward wall-clock/NTP jumps without triggering future-timestamp validation failures.
    public func resolvedCommitInterval(
        at now: Date,
        explicitEndedAtUtc: Date? = nil,
        monotonic sample: MonotonicSample? = nil,
        maxFutureSkewSeconds: Int = EventValidator.maxFutureSkewSeconds
    ) -> (startedAtUtc: Date, endedAtUtc: Date) {
        if let explicitEndedAtUtc {
            return (startedAtUtc: startedAtUtc, endedAtUtc: explicitEndedAtUtc)
        }
        guard hasValidMonotonicAnchor(for: sample) else {
            return (startedAtUtc: startedAtUtc, endedAtUtc: now)
        }
        let elapsed = elapsedSeconds(at: now, monotonic: sample)
        let latestAllowed = now.addingTimeInterval(TimeInterval(maxFutureSkewSeconds))
        let candidateEnd = startedAtUtc.addingTimeInterval(elapsed)

        if startedAtUtc <= latestAllowed && candidateEnd <= latestAllowed {
            return (startedAtUtc: startedAtUtc, endedAtUtc: candidateEnd)
        }
        // Wall clock jumped backward past tolerance while timer was running: anchor end to the
        // corrected current wall clock while preserving the exact monotonic sleep duration.
        return (startedAtUtc: now.addingTimeInterval(-elapsed), endedAtUtc: now)
    }
}

extension ActiveFeedDraft {
    /// True when the active (unpaused) segment has a same-boot monotonic resume anchor.
    public func hasValidMonotonicAnchor(for sample: MonotonicSample?) -> Bool {
        guard !isPaused,
            let sample,
            let bootSessionId,
            let lastResumedMonotonicSeconds,
            !bootSessionId.isEmpty,
            bootSessionId == sample.bootSessionId,
            lastResumedMonotonicSeconds.isFinite,
            sample.continuousSeconds.isFinite,
            sample.continuousSeconds >= lastResumedMonotonicSeconds
        else {
            return false
        }
        return true
    }

    /// Computes a sleep-safe monotonic resume anchor relative to `now` when `resumedAtUtc <= now`.
    public static func monotonicResumeAnchor(
        for resumedAtUtc: Date,
        at now: Date,
        sample: MonotonicSample?
    ) -> (bootSessionId: String?, lastResumedMonotonicSeconds: Double?) {
        guard let sample,
            !sample.bootSessionId.isEmpty,
            sample.continuousSeconds.isFinite,
            resumedAtUtc <= now
        else {
            return (nil, nil)
        }
        let backdatedOffset = now.timeIntervalSince(resumedAtUtc)
        let anchorSeconds = sample.continuousSeconds - backdatedOffset
        guard anchorSeconds.isFinite else {
            return (nil, nil)
        }
        return (sample.bootSessionId, anchorSeconds)
    }

    /// Sleep-safe accumulated left/right/total breastfeeding seconds. Uses monotonic delta
    /// when in the same boot session, falling back cleanly to `lastResumedAtUtc` after reboots.
    public func elapsedSeconds(
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> (left: Int, right: Int, total: Int) {
        var left = max(0, leftAccumulatedSeconds)
        var right = max(0, rightAccumulatedSeconds)
        if !isPaused {
            let delta: Int
            if hasValidMonotonicAnchor(for: sample),
                let sample,
                let lastResumedMonotonicSeconds
            {
                delta = max(0, Int((sample.continuousSeconds - lastResumedMonotonicSeconds).rounded(.down)))
            } else if let lastResumedAtUtc {
                delta = max(0, Int(now.timeIntervalSince(lastResumedAtUtc).rounded(.down)))
            } else {
                delta = 0
            }

            if activeSide == .right {
                right += delta
            } else {
                left += delta
            }
        }
        return (left: left, right: right, total: left + right)
    }

    /// True only when monotonic tracking is unavailable for the active segment and wall-clock
    /// time rolled back earlier than the persisted timestamps.
    public func hasClockRollback(
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> Bool {
        if hasValidMonotonicAnchor(for: sample) {
            return false
        }
        if isPaused, let sample, let bootSessionId, bootSessionId == sample.bootSessionId {
            return false
        }
        if now < startedAtUtc { return true }
        if !isPaused, let lastResumedAtUtc, now < lastResumedAtUtc { return true }
        return false
    }

    public func isLongRunning(
        at now: Date,
        thresholdHours: Double = 4.0,
        monotonic sample: MonotonicSample? = nil
    ) -> Bool {
        let total = elapsedSeconds(at: now, monotonic: sample).total
        return Double(total) >= thresholdHours * 3600.0
    }

    public func switchingSide(
        to newSide: BreastSide,
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> ActiveFeedDraft {
        let normalizedNewSide: BreastSide = (newSide == .right) ? .right : .left
        let counts = elapsedSeconds(at: now, monotonic: sample)
        var copy = self
        copy.leftAccumulatedSeconds = counts.left
        copy.rightAccumulatedSeconds = counts.right
        copy.activeSide = normalizedNewSide
        copy.lastResumedAtUtc = isPaused ? nil : now
        if isPaused {
            copy.lastResumedMonotonicSeconds = nil
        } else if let sample {
            copy.bootSessionId = sample.bootSessionId
            copy.lastResumedMonotonicSeconds = sample.continuousSeconds
        } else {
            copy.bootSessionId = nil
            copy.lastResumedMonotonicSeconds = nil
        }
        return copy
    }

    public func pausing(
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> ActiveFeedDraft {
        if isPaused { return self }
        let counts = elapsedSeconds(at: now, monotonic: sample)
        var copy = self
        copy.leftAccumulatedSeconds = counts.left
        copy.rightAccumulatedSeconds = counts.right
        copy.isPaused = true
        copy.lastResumedAtUtc = nil
        copy.lastResumedMonotonicSeconds = nil
        return copy
    }

    public func resuming(
        at now: Date,
        monotonic sample: MonotonicSample? = nil
    ) -> ActiveFeedDraft {
        if !isPaused { return self }
        var copy = self
        copy.isPaused = false
        copy.lastResumedAtUtc = now
        if let sample {
            copy.bootSessionId = sample.bootSessionId
            copy.lastResumedMonotonicSeconds = sample.continuousSeconds
        } else {
            copy.bootSessionId = nil
            copy.lastResumedMonotonicSeconds = nil
        }
        return copy
    }

    /// Resolves `(occurredAtUtc, endedAtUtc)` when stopping a nursing timer so backward
    /// wall-clock jumps never fail `feedEndBeforeStart` or `futureTimestamp` validation.
    public func resolvedCommitBounds(
        at now: Date,
        totalDurationSeconds: Int,
        maxFutureSkewSeconds: Int = EventValidator.maxFutureSkewSeconds
    ) -> (occurredAtUtc: Date, endedAtUtc: Date) {
        let latestAllowed = now.addingTimeInterval(TimeInterval(maxFutureSkewSeconds))
        if startedAtUtc <= now && startedAtUtc <= latestAllowed {
            return (occurredAtUtc: startedAtUtc, endedAtUtc: now)
        }
        let safeDuration = max(0, totalDurationSeconds)
        return (occurredAtUtc: now.addingTimeInterval(-TimeInterval(safeDuration)), endedAtUtc: now)
    }

    public func resolvedBreastSide() -> BreastSide {
        if leftAccumulatedSeconds > 0 && rightAccumulatedSeconds > 0 {
            return .both
        }
        if leftAccumulatedSeconds > 0 {
            return .left
        }
        if rightAccumulatedSeconds > 0 {
            return .right
        }
        return activeSide == .right ? .right : .left
    }
}
