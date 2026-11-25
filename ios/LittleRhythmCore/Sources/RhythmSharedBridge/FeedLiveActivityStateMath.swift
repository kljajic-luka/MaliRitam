import Foundation
import RhythmDomain

/// Pure, testable Lock Screen `ContentState` transition math for spooled breastfeeding Live Activity actions.
/// Shared across `LittleRhythmApp` and unit-tested in `LittleRhythmCoreTests` on Linux and macOS.
public struct FeedLiveActivityTimerState: Equatable, Sendable {
    public var activeSide: BreastSide
    public var isPaused: Bool
    public var timerAnchorUtc: Date
    public var pausedElapsedSeconds: Int
    public var leftSeconds: Int
    public var rightSeconds: Int

    public init(
        activeSide: BreastSide,
        isPaused: Bool,
        timerAnchorUtc: Date,
        pausedElapsedSeconds: Int,
        leftSeconds: Int,
        rightSeconds: Int
    ) {
        self.activeSide = activeSide == .right ? .right : .left
        self.isPaused = isPaused
        self.timerAnchorUtc = timerAnchorUtc
        self.pausedElapsedSeconds = max(0, pausedElapsedSeconds)
        self.leftSeconds = max(0, leftSeconds)
        self.rightSeconds = max(0, rightSeconds)
    }

    /// Settles accumulated time on the current side at `now` without double-counting `pausedElapsedSeconds`
    /// (since `timerAnchorUtc` already encodes `now - currentSideAccumulated` whenever `!isPaused`),
    /// then flips to `targetSide` (or the opposite side when `targetSide == nil`).
    public func switchingSide(
        at now: Date,
        targetSide: BreastSide? = nil
    ) -> FeedLiveActivityTimerState {
        var next = self
        let currentSide = next.activeSide
        let activeSideTotal: Int
        if next.isPaused {
            activeSideTotal = max(0, next.pausedElapsedSeconds)
        } else {
            activeSideTotal = max(0, Int(now.timeIntervalSince(next.timerAnchorUtc).rounded(.down)))
        }

        if currentSide == .right {
            next.rightSeconds = max(next.rightSeconds, activeSideTotal)
        } else {
            next.leftSeconds = max(next.leftSeconds, activeSideTotal)
        }

        let flipped: BreastSide
        if let targetSide {
            flipped = targetSide == .right ? .right : .left
        } else {
            flipped = currentSide == .right ? .left : .right
        }
        let newSideAccumulated = flipped == .right ? next.rightSeconds : next.leftSeconds
        next.activeSide = flipped
        next.pausedElapsedSeconds = newSideAccumulated
        next.timerAnchorUtc = next.isPaused ? now : now.addingTimeInterval(-TimeInterval(newSideAccumulated))
        return next
    }

    /// Toggles pause/resume at `now`, preserving accumulated durations on both sides.
    public func togglingPause(at now: Date) -> FeedLiveActivityTimerState {
        var next = self
        if next.isPaused {
            next.isPaused = false
            next.timerAnchorUtc = now.addingTimeInterval(-TimeInterval(max(0, next.pausedElapsedSeconds)))
        } else {
            let elapsed = max(0, Int(now.timeIntervalSince(next.timerAnchorUtc).rounded(.down)))
            next.isPaused = true
            next.pausedElapsedSeconds = elapsed
            next.timerAnchorUtc = now
            if next.activeSide == .right {
                next.rightSeconds = max(next.rightSeconds, elapsed)
            } else {
                next.leftSeconds = max(next.leftSeconds, elapsed)
            }
        }
        return next
    }
}
