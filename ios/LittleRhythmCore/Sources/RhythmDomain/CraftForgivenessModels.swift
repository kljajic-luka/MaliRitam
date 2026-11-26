import Foundation

/// Anchor point used for relative "time since last feed" readouts across Home, Widgets, and Shift Handoff.
public enum FeedTimestampAnchor: String, Codable, CaseIterable, Equatable, Sendable {
    case start
    case end

    /// Resolves the effective timestamp for a feed event, clamping end-anchored values so
    /// manual quick-duration entries logged at `now` never compute a future timestamp.
    public func effectiveDate(for event: BabyEvent, now: Date) -> Date {
        guard self == .end, case .feed(let details) = event.payload else {
            return event.occurredAtUtc
        }
        if let endedAtUtc = details.endedAtUtc {
            return min(endedAtUtc, now)
        }
        let durationSeconds = max(0, details.leftDurationSeconds ?? 0) + max(0, details.rightDurationSeconds ?? 0)
        if durationSeconds > 0 {
            let candidate = event.occurredAtUtc.addingTimeInterval(TimeInterval(durationSeconds))
            return candidate <= now ? candidate : event.occurredAtUtc
        }
        return event.occurredAtUtc
    }

    /// True when the event is a feed carrying an explicit end time or positive nursing duration.
    public static func isTimedFeed(_ event: BabyEvent) -> Bool {
        guard case .feed(let details) = event.payload else { return false }
        if details.endedAtUtc != nil { return true }
        return max(0, details.leftDurationSeconds ?? 0) + max(0, details.rightDurationSeconds ?? 0) > 0
    }
}

/// Active timer kind supported by zero-popup `< 20 min` resume.
public enum ResumedTimerKind: String, Codable, Equatable, Sendable {
    case feed
    case sleep
}

/// Transient local metadata linking an active resumed timer draft back to its soft-deleted original event.
/// Always stripped to `nil` during `JSONBackupCodec.exportBackup` and cleared on `eraseAllData()`.
public struct ResumedTimerSessionMeta: Codable, Equatable, Sendable {
    public let draftId: UUID
    public let originalEventId: UUID
    public let originalStartedAtUtc: Date
    public let originalEndedAtUtc: Date
    public let gapSeconds: Int
    public var includeGap: Bool
    public let gapTargetSide: BreastSide?
    public let originalNote: String?

    public init(
        draftId: UUID,
        originalEventId: UUID,
        originalStartedAtUtc: Date,
        originalEndedAtUtc: Date,
        gapSeconds: Int,
        includeGap: Bool,
        gapTargetSide: BreastSide? = nil,
        originalNote: String? = nil
    ) {
        self.draftId = draftId
        self.originalEventId = originalEventId
        self.originalStartedAtUtc = originalStartedAtUtc
        self.originalEndedAtUtc = originalEndedAtUtc
        self.gapSeconds = max(0, gapSeconds)
        self.includeGap = includeGap
        self.gapTargetSide = gapTargetSide
        self.originalNote = originalNote
    }

    /// Carries forward `originalNote` when `newNote` is empty, or joins both safely within `maxLength`.
    public static func mergeNotes(
        originalNote: String?,
        newNote: String?,
        maxLength: Int = EventValidator.maxNoteLength
    ) -> String? {
        let orig = originalNote?.trimmingCharacters(in: .whitespacesAndNewlines)
        let added = newNote?.trimmingCharacters(in: .whitespacesAndNewlines)
        let hasOrig = !(orig ?? "").isEmpty
        let hasAdded = !(added ?? "").isEmpty
        if hasOrig, hasAdded, let orig, let added {
            let joined = "\(orig) · \(added)"
            return joined.count <= maxLength ? joined : String(joined.prefix(maxLength))
        }
        if hasAdded, let added {
            return added.count <= maxLength ? added : String(added.prefix(maxLength))
        }
        if hasOrig, let orig {
            return orig.count <= maxLength ? orig : String(orig.prefix(maxLength))
        }
        return nil
    }
}

/// Result returned when atomically resuming a recently completed event or toggling its gap inclusion.
public enum ResumedTimerDraft: Equatable, Sendable {
    case feed(ActiveFeedDraft, ResumedTimerSessionMeta)
    case sleep(ActiveSleepDraft, ResumedTimerSessionMeta)
}

/// Domain errors for `< 20 min` timer resume and inline gap toggling.
public enum TimerResumeError: Error, Equatable, Sendable {
    case eventNotResumable(UUID)
    case noResumedTimerMeta(ResumedTimerKind)
}

/// Pure resolver suggesting the opposite breast side after a single-side nursing session.
public enum OppositeBreastResolver {
    public static func nextSide(after previousSide: BreastSide?) -> BreastSide? {
        switch previousSide {
        case .left: return .right
        case .right: return .left
        case .both, nil: return nil
        }
    }
}

/// Single most recent resumable feed and/or sleep event IDs within the 20-minute window.
public struct ResumableTimerCandidates: Equatable, Sendable {
    public let feedEventId: UUID?
    public let sleepEventId: UUID?

    public init(feedEventId: UUID? = nil, sleepEventId: UUID? = nil) {
        self.feedEventId = feedEventId
        self.sleepEventId = sleepEventId
    }

    public func isResumable(eventId: UUID) -> Bool {
        eventId == feedEventId || eventId == sleepEventId
    }
}

/// Pure eligibility resolver for `< 20 min` zero-popup timer resume (`ADR-026`).
public enum ResumableTimerResolver {
    public static let maxResumeWindowSeconds: TimeInterval = 1_200

    public static func isEligibleFeed(
        _ event: BabyEvent,
        babyId: UUID,
        activeFeed: ActiveFeedDraft?,
        now: Date
    ) -> Bool {
        guard activeFeed == nil, event.babyId == babyId, !event.isDeleted,
            case .feed(let details) = event.payload,
            details.method == .breast,
            let endedAtUtc = details.endedAtUtc
        else { return false }
        let elapsed = now.timeIntervalSince(endedAtUtc)
        return elapsed >= 0 && elapsed <= maxResumeWindowSeconds
    }

    public static func isEligibleSleep(
        _ event: BabyEvent,
        babyId: UUID,
        activeSleep: ActiveSleepDraft?,
        now: Date
    ) -> Bool {
        guard activeSleep == nil, event.babyId == babyId, !event.isDeleted,
            case .sleep(let details) = event.payload,
            details.endedAtUtc > event.occurredAtUtc
        else { return false }
        let elapsed = now.timeIntervalSince(details.endedAtUtc)
        return elapsed >= 0 && elapsed <= maxResumeWindowSeconds
    }

    public static func resolve(
        events: [BabyEvent],
        babyId: UUID,
        activeFeed: ActiveFeedDraft?,
        activeSleep: ActiveSleepDraft?,
        now: Date
    ) -> ResumableTimerCandidates {
        let bestFeed =
            events
            .filter { isEligibleFeed($0, babyId: babyId, activeFeed: activeFeed, now: now) }
            .max { lhs, rhs in
                let lhsEnd = endedAt(of: lhs) ?? lhs.occurredAtUtc
                let rhsEnd = endedAt(of: rhs) ?? rhs.occurredAtUtc
                if lhsEnd != rhsEnd { return lhsEnd < rhsEnd }
                if lhs.occurredAtUtc != rhs.occurredAtUtc { return lhs.occurredAtUtc < rhs.occurredAtUtc }
                return lhs.id.uuidString < rhs.id.uuidString
            }

        let bestSleep =
            events
            .filter { isEligibleSleep($0, babyId: babyId, activeSleep: activeSleep, now: now) }
            .max { lhs, rhs in
                let lhsEnd = endedAt(of: lhs) ?? lhs.occurredAtUtc
                let rhsEnd = endedAt(of: rhs) ?? rhs.occurredAtUtc
                if lhsEnd != rhsEnd { return lhsEnd < rhsEnd }
                if lhs.occurredAtUtc != rhs.occurredAtUtc { return lhs.occurredAtUtc < rhs.occurredAtUtc }
                return lhs.id.uuidString < rhs.id.uuidString
            }

        return ResumableTimerCandidates(feedEventId: bestFeed?.id, sleepEventId: bestSleep?.id)
    }

    private static func endedAt(of event: BabyEvent) -> Date? {
        switch event.payload {
        case .feed(let details): return details.endedAtUtc
        case .sleep(let details): return details.endedAtUtc
        case .diaper, .tummyTime: return nil
        }
    }
}

/// Pure Sendable math for the 1-thumb magnetic backfill scrubber (`0..720` min ago, 45%/55% progressive split).
public enum BackfillScrubberMath {
    public static let maxMinutes: Int = 720
    public static let nearZoneMinutes: Double = 60.0
    public static let nearZoneTrackFraction: Double = 0.45

    public static func clampedStepMinutes(_ raw: Int) -> Int { raw == 1 ? 1 : 5 }

    public static func clampedMinutesAgo(_ raw: Int) -> Int { min(max(raw, 0), maxMinutes) }

    public static func snappedMinutesAgo(_ raw: Double, stepMinutes: Int) -> Int {
        let step = clampedStepMinutes(stepMinutes)
        let clamped = min(max(raw, 0), Double(maxMinutes))
        let snapped = Int((clamped / Double(step)).rounded()) * step
        return clampedMinutesAgo(snapped)
    }

    /// Maps normalized distance from `Now` (`0.0` = `0m`, `1.0` = `720m`) using a 45%/55% progressive split.
    public static func minutesAgo(forNormalizedDistance distance: Double, stepMinutes: Int) -> Int {
        let clamped = min(max(distance, 0), 1)
        let rawMinutes: Double
        if clamped <= nearZoneTrackFraction {
            rawMinutes = (clamped / nearZoneTrackFraction) * nearZoneMinutes
        } else {
            let farFraction = (clamped - nearZoneTrackFraction) / (1.0 - nearZoneTrackFraction)
            rawMinutes = nearZoneMinutes + farFraction * (Double(maxMinutes) - nearZoneMinutes)
        }
        return snappedMinutesAgo(rawMinutes, stepMinutes: stepMinutes)
    }

    /// Inverse mapping from `0..720` minutes ago to normalized distance from `Now` (`0.0`..`1.0`).
    public static func normalizedDistance(forMinutesAgo minutesAgo: Int) -> Double {
        let minutes = Double(clampedMinutesAgo(minutesAgo))
        if minutes <= nearZoneMinutes {
            return (minutes / nearZoneMinutes) * nearZoneTrackFraction
        }
        return nearZoneTrackFraction
            + ((minutes - nearZoneMinutes) / (Double(maxMinutes) - nearZoneMinutes)) * (1.0 - nearZoneTrackFraction)
    }

    /// Right-anchored track position (`1.0` = right edge / `Now`, `0.0` = left edge / `-12h`).
    public static func trackPosition(forMinutesAgo minutesAgo: Int) -> Double {
        1.0 - normalizedDistance(forMinutesAgo: minutesAgo)
    }

    /// Converts a right-anchored track position (`0.0`..`1.0`) to snapped minutes ago (`0..720`).
    public static func minutesAgo(forTrackPosition position: Double, stepMinutes: Int) -> Int {
        minutesAgo(forNormalizedDistance: 1.0 - position, stepMinutes: stepMinutes)
    }

    public static func date(forMinutesAgo minutesAgo: Int, now: Date) -> Date {
        now.addingTimeInterval(-TimeInterval(clampedMinutesAgo(minutesAgo) * 60))
    }

    public static func minutesAgo(for date: Date, now: Date) -> Int {
        let delta = now.timeIntervalSince(date)
        guard delta > 0 else { return 0 }
        return clampedMinutesAgo(Int((delta / 60.0).rounded()))
    }

    public static func isWithinScrubberWindow(_ date: Date, now: Date) -> Bool {
        let delta = now.timeIntervalSince(date)
        return delta >= 0 && delta <= TimeInterval(maxMinutes * 60)
    }

    /// Clamps a `< 12h` sleep start candidate so `now - 12h <= start < end <= now`.
    public static func clampedSleepStart(
        _ candidate: Date,
        end: Date,
        now: Date,
        minimumDurationSeconds: TimeInterval = 60
    ) -> Date {
        let clampedEnd = min(end, now)
        let minStart = now.addingTimeInterval(-TimeInterval(maxMinutes * 60))
        let maxStart = max(minStart, clampedEnd.addingTimeInterval(-max(1, minimumDurationSeconds)))
        return min(max(candidate, minStart), maxStart)
    }

    /// Clamps a `< 12h` sleep end candidate so `start < end <= now`.
    public static func clampedSleepEnd(
        _ candidate: Date,
        start: Date,
        now: Date,
        minimumDurationSeconds: TimeInterval = 60
    ) -> Date {
        let minEnd = min(now, start.addingTimeInterval(max(1, minimumDurationSeconds)))
        return min(max(candidate, minEnd), now)
    }
}
