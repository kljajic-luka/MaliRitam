import Foundation

/// Abstraction over wall-clock time, timezone, and optional monotonic uptime for testing.
public protocol Clock: Sendable {
    var now: Date { get }
    var timeZone: TimeZone { get }
    func monotonicSample() -> MonotonicSample?
}

extension Clock {
    public func monotonicSample() -> MonotonicSample? {
        nil
    }
}

/// Live system clock reading the device's current instant, timezone, and monotonic uptime.
public struct SystemClock: Clock, Sendable {
    public init() {}

    public var now: Date {
        Date()
    }

    public var timeZone: TimeZone {
        TimeZone.current
    }

    public func monotonicSample() -> MonotonicSample? {
        SystemMonotonicClock.currentSample()
    }
}

/// Deterministic fixed clock for unit tests and synthetic scenarios.
public struct FixedClock: Clock, Sendable {
    public var now: Date
    public var timeZone: TimeZone
    public var bootSessionId: String?
    public var monotonicSeconds: Double?

    public init(
        now: Date,
        timeZone: TimeZone = TimeZone(identifier: "Europe/Belgrade") ?? .gmt,
        bootSessionId: String? = nil,
        monotonicSeconds: Double? = nil
    ) {
        self.now = now
        self.timeZone = timeZone
        self.bootSessionId = bootSessionId
        self.monotonicSeconds = monotonicSeconds
    }

    public func monotonicSample() -> MonotonicSample? {
        guard let bootSessionId, let monotonicSeconds else {
            return nil
        }
        return MonotonicSample(
            bootSessionId: bootSessionId,
            continuousSeconds: monotonicSeconds
        )
    }
}
