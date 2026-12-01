import Foundation

/// Active display window for Ritam Concept C (`ADR-034`, Spec §6.2, `FD #15`).
public enum RhythmConceptCDisplayMode: Equatable, Hashable, Sendable {
    /// Rolling overnight window (`18:00` → `now`, default when opening Ritam during `21:00–07:00`).
    case tonight
    /// Local calendar day (`0` = today, `1` = yesterday, …, `6` = six days ago; `00:00–24:00`).
    case calendarDay(Int)
}

/// One continuous sleep arc on the Concept C 24-hour ring (never split at `06:30`/`20:00`,
/// and bridged as a single block across midnight when displayed in `.tonight`).
public struct RhythmConceptCSleepBlock: Identifiable, Equatable, Sendable {
    public let id: String
    public let startUtc: Date
    public let endUtc: Date
    public let originalStartUtc: Date
    public let originalEndUtc: Date
    public let startMinute: Double
    public let endMinute: Double
    public let wrapsMidnight: Bool
    public let durationSeconds: TimeInterval
    public let fullDurationSeconds: TimeInterval
    public let isActive: Bool
    public let isBridgedAcrossMidnight: Bool

    public var durationMinutes: Int { max(0, Int((durationSeconds / 60.0).rounded())) }
    public var fullDurationMinutes: Int { max(0, Int((fullDurationSeconds / 60.0).rounded())) }
}

/// Outer-orbit feed dot marker on the Concept C 24-hour ring.
public struct RhythmConceptCFeedMarker: Identifiable, Equatable, Sendable {
    public let id: String
    public let occurredAtUtc: Date
    public let minuteOfDay: Double
    public let method: FeedMethod?
    public let breastSide: BreastSide?
    public let volumeMl: Int?
}

/// Inner-edge diaper tick marker on the Concept C 24-hour ring.
public struct RhythmConceptCDiaperMarker: Identifiable, Equatable, Sendable {
    public let id: String
    public let occurredAtUtc: Date
    public let minuteOfDay: Double
    public let diaperType: DiaperType?
}

/// Unified selectable/scrubbable event reference on the Concept C ring.
public enum RhythmConceptCEventRef: Equatable, Sendable {
    case sleep(RhythmConceptCSleepBlock)
    case feed(RhythmConceptCFeedMarker)
    case diaper(RhythmConceptCDiaperMarker)

    public var id: String {
        switch self {
        case .sleep(let block): return "sleep:\(block.id)"
        case .feed(let marker): return "feed:\(marker.id)"
        case .diaper(let marker): return "diaper:\(marker.id)"
        }
    }

    public var anchorMinute: Double {
        switch self {
        case .sleep(let block):
            return RhythmConceptCGeometry.midpointMinute(
                startMinute: block.startMinute, endMinute: block.endMinute, wrapsMidnight: block.wrapsMidnight
            )
        case .feed(let marker): return marker.minuteOfDay
        case .diaper(let marker): return marker.minuteOfDay
        }
    }
}

/// Complete pure-Core state for one Concept C 24-hour ring view.
public struct RhythmConceptCSnapshot: Equatable, Sendable {
    public let mode: RhythmConceptCDisplayMode
    public let dateKey: String
    public let windowStartUtc: Date
    public let windowEndUtc: Date
    public let sleepBlocks: [RhythmConceptCSleepBlock]
    public let feedMarkers: [RhythmConceptCFeedMarker]
    public let diaperMarkers: [RhythmConceptCDiaperMarker]
    public let totalSleepMinutes: Int
    public let daySleepMinutes: Int
    public let nightSleepMinutes: Int
    public let longestSleepMinutes: Int
    public let feedCount: Int
    public let diaperCount: Int
    public let activeSleepStartedAtUtc: Date?
    public let nowMinuteOfDay: Double?
    public let futureStartMinute: Double?
    public let futureEndMinute: Double?
    public let spannedDayIndices: [Int]
    public let hourlySleepMinutes: [Int]
    public let hasAnyRecords: Bool
}

/// One row of the non-scrolling 7-day linear strip below the Concept C ring.
public struct RhythmStripDayRow: Identifiable, Equatable, Sendable {
    public var id: String { dateKey }
    public let dateKey: String
    public let date: Date
    public let dayIndex: Int
    public let sleepBlocks: [RhythmConceptCSleepBlock]
    public let feedMinutes: [Double]
    public let diaperMinutes: [Double]
    public let nowMinuteOfDay: Double?
    public let totalSleepMinutes: Int
    public let feedCount: Int
    public let diaperCount: Int
    public let hasAnyRecords: Bool
}
