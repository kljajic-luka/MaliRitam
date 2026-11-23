import Foundation

/// Abstraction over wall-clock time and timezone for deterministic testing.
public protocol Clock: Sendable {
    var now: Date { get }
    var timeZone: TimeZone { get }
}

/// Live system clock reading the device's current instant and timezone.
public struct SystemClock: Clock, Sendable {
    public init() {}

    public var now: Date {
        Date()
    }

    public var timeZone: TimeZone {
        TimeZone.current
    }
}

/// Deterministic fixed clock for unit tests and synthetic scenarios.
public struct FixedClock: Clock, Sendable {
    public var now: Date
    public var timeZone: TimeZone

    public init(
        now: Date,
        timeZone: TimeZone = TimeZone(identifier: "Europe/Belgrade") ?? .gmt
    ) {
        self.now = now
        self.timeZone = timeZone
    }
}
