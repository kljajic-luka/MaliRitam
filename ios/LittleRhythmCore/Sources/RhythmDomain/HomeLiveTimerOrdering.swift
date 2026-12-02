import Foundation

/// Identifies a live timer row inside Home's unified live surface (`CALM-UX-003`).
public enum HomeLiveTimerKind: String, Equatable, Hashable, Sendable {
    case sleep
    case feed
}

/// Ordered slot inside Home's unified live timer surface with primary/secondary visual weight.
public struct HomeLiveTimerSlot: Equatable, Hashable, Sendable, Identifiable {
    public let kind: HomeLiveTimerKind
    public let isPrimary: Bool
    public var id: HomeLiveTimerKind { kind }

    public init(kind: HomeLiveTimerKind, isPrimary: Bool) {
        self.kind = kind
        self.isPrimary = isPrimary
    }
}

/// Visual density for Home's unified live timer surface (`CALM-UX-003`, Audit v2 #3).
public enum HomeLiveTimerDensity: String, Equatable, Hashable, Sendable {
    /// Single active timer: spacious card with hero mascot and `.largeTitle` elapsed digits.
    case standard
    /// Both sleep and nursing timers active simultaneously: compact chrome so Danas stays above the pads.
    case compactDual

    public var isCompactDual: Bool { self == .compactDual }
    public var showsHeroMascot: Bool { self == .standard }
}

/// Relative elapsed-digit scale for live timer rows so primary/secondary hierarchy stays clear in both densities.
public enum HomeLiveTimerDigitScale: String, Equatable, Hashable, Sendable {
    /// Single-timer primary readout (`.largeTitle`).
    case large
    /// Compact dual-timer primary readout or standard secondary readout (`.title2`).
    case medium
    /// Compact dual-timer secondary readout (`.title3`).
    case compact
}

/// Pure ordering, layout density, and Night Calm button-fill resolver for Home's unified live timer surface (`CALM-UX-003`).
public enum HomeLiveTimerOrdering {
    /// Most recently started timer goes on top (`isPrimary = true`);
    /// older sits below (`isPrimary = false`). Simultaneous starts break ties to sleep first.
    public static func orderedSlots(sleepStartedAt: Date?, feedStartedAt: Date?) -> [HomeLiveTimerSlot] {
        switch (sleepStartedAt, feedStartedAt) {
        case (nil, nil):
            return []
        case (.some, nil):
            return [HomeLiveTimerSlot(kind: .sleep, isPrimary: true)]
        case (nil, .some):
            return [HomeLiveTimerSlot(kind: .feed, isPrimary: true)]
        case (let sleepStart?, let feedStart?):
            if feedStart > sleepStart {
                return [
                    HomeLiveTimerSlot(kind: .feed, isPrimary: true), HomeLiveTimerSlot(kind: .sleep, isPrimary: false),
                ]
            }
            return [HomeLiveTimerSlot(kind: .sleep, isPrimary: true), HomeLiveTimerSlot(kind: .feed, isPrimary: false)]
        }
    }

    /// Switches to `.compactDual` when both sleep and feed timers run simultaneously (`slots.count > 1`).
    public static func layoutDensity(for slots: [HomeLiveTimerSlot]) -> HomeLiveTimerDensity {
        slots.count > 1 ? .compactDual : .standard
    }

    /// Resolves elapsed-digit typography scale for a timer row under the active layout density.
    public static func digitScale(isPrimary: Bool, density: HomeLiveTimerDensity) -> HomeLiveTimerDigitScale {
        switch (density, isPrimary) {
        case (.standard, true): .large
        case (.standard, false): .medium
        case (.compactDual, true): .medium
        case (.compactDual, false): .compact
        }
    }

    /// True during Night Calm (`21:00–07:00`) on Night palette so primary timer buttons use tonal fill (`REQ-5`).
    public static func usesNightTonalMainButton(date: Date, timeZone: TimeZone, resolvedTheme: ResolvedTheme) -> Bool {
        resolvedTheme == .night && MotionResolver.isNightCalm(date: date, timeZone: timeZone)
    }
}
