import Foundation

/// What follows a confirmed write on Home (`ADR-042` decision 6, bedside spec §4). t = 0 is the store's confirmation;
/// the numbers (+60 ms) and the pill (+110 ms) keep their `MotionResolver` delays.
public enum BedsideMoment {
    /// The pad icon becomes a soft check this long after the save, then returns after `checkHoldSeconds`.
    public static let checkDelaySeconds = 0.12
    public static let checkHoldSeconds = 1.0
    /// The hedgehog notices a saved feed or diaper this long after the save.
    public static let witnessDelaySeconds = 0.15

    /// A timer-start pill comes back from its sheet only in its first minute (Product Owner, 2026-12-21), so a late
    /// Poništi never wipes a long feed or sleep. A clock that moved backwards counts as late.
    public static func startPillMayReturn(shownAt: Date, now: Date) -> Bool {
        (0..<60).contains(now.timeIntervalSince(shownAt))
    }

    /// The pad that shows the check for a saved entry. Timer starts save no entry, so they never check a pad.
    public static func checkedPad(for savedKind: EventKind) -> BedsidePad? {
        switch savedKind {
        case .feed: return .feed
        case .diaper: return .diaper
        case .sleep: return .sleep
        case .tummyTime: return nil
        }
    }
}
