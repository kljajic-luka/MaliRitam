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

/// Pure ordering and Night Calm button-fill resolver for Home's unified live timer surface (`CALM-UX-003`).
public enum HomeLiveTimerOrdering {
    /// Most recently started timer goes on top (`isPrimary = true`, `.largeTitle`);
    /// older sits below (`isPrimary = false`, `.title2`). Simultaneous starts break ties to sleep first.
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

    /// True during Night Calm (`21:00–07:00`) on Night palette so primary timer buttons use tonal fill (`REQ-5`).
    public static func usesNightTonalMainButton(date: Date, timeZone: TimeZone, resolvedTheme: ResolvedTheme) -> Bool {
        resolvedTheme == .night && MotionResolver.isNightCalm(date: date, timeZone: timeZone)
    }
}
