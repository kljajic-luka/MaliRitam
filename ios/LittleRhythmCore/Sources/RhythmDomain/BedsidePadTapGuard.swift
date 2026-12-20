import Foundation

/// Per-pad tap guard that replaces the protection the capture sheet used to give (`ADR-042` decision 3).
///
/// - After a pad saves or changes its word, that pad ignores taps for 1.0 s.
/// - After a pad opens its tray, a second tap on it within 0.35 s is ignored, so a double tap leaves the tray open.
/// - Each pad keeps its own window; one pad never blocks another.
///
/// `now` is monotonic uptime since any fixed origin (for example `ContinuousClock`), never wall-clock time,
/// and whole-unit `Duration` math keeps the window edges exact. Ignored taps get no haptic and no copy.
public struct BedsidePadTapGuard: Equatable, Sendable {
    public static let commitWindow: Duration = .milliseconds(1_000)
    public static let trayOpenWindow: Duration = .milliseconds(350)

    private struct Window: Equatable, Sendable {
        let start: Duration
        let length: Duration
    }

    private var windows: [BedsidePad: Window] = [:]

    public init() {}

    /// True when a tap on `pad` at `now` should act.
    ///
    /// A clock that reads earlier than the window start (an uptime reset) releases the pad,
    /// so a pad can never stay stuck at 3 a.m.
    public func accepts(_ pad: BedsidePad, at now: Duration) -> Bool {
        guard let window = windows[pad] else { return true }
        if now < window.start { return true }
        return now - window.start >= window.length
    }

    /// Call when the pad's save succeeds or its word changes (Spavanje ↔ Završi san, Hranjenje ↔ Završi podoj).
    public mutating func recordCommit(on pad: BedsidePad, at now: Duration) {
        windows[pad] = Window(start: now, length: Self.commitWindow)
    }

    /// Call when the pad opens its tray.
    public mutating func recordTrayOpened(on pad: BedsidePad, at now: Duration) {
        windows[pad] = Window(start: now, length: Self.trayOpenWindow)
    }
}
