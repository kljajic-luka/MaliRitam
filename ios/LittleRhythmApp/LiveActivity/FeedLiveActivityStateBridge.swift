import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Main-app ActivityKit state updater for Lock Screen & Dynamic Island breastfeeding Live Activities.
/// Keeps `FeedLiveActivityIntents.swift` compact (`< 230` lines) while handling both unlocked SQLite
/// commits and durably spooled Class C lock-screen mutations.
enum FeedLiveActivityStateBridge {
    struct CommittedFeedState: Sendable {
        let draft: ActiveFeedDraft
        let locale: AppLocale
        let timeZone: TimeZone
        let now: Date
        let monotonic: MonotonicSample?
    }

    static func currentDisplayedNextSide() -> BreastSide? {
        #if canImport(ActivityKit) && os(iOS)
        guard let current = Activity<FeedActivityAttributes>.activities.first else {
            return nil
        }
        return current.content.state.activeSide == .right ? .left : .right
        #else
        return nil
        #endif
    }

    static func updateActivities(from state: CommittedFeedState) async {
        #if canImport(ActivityKit) && os(iOS)
        let contentState = FeedActivityAttributes.ContentState.make(
            from: state.draft,
            locale: state.locale,
            timeZone: state.timeZone,
            now: state.now,
            monotonic: state.monotonic
        )
        let content = ActivityContent(state: contentState, staleDate: nil)
        for activity in Activity<FeedActivityAttributes>.activities {
            if activity.attributes.draftId == state.draft.id {
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
        #else
        _ = state
        #endif
    }

    static func applySpooledSwitchSide(at now: Date, targetSide: BreastSide?) async {
        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<FeedActivityAttributes>.activities {
            var next = activity.content.state
            let currentSide = next.activeSide
            let delta = next.isPaused ? 0 : max(0, Int(now.timeIntervalSince(next.timerAnchorUtc).rounded(.down)))
            if currentSide == .right {
                next.rightSeconds = max(next.rightSeconds, next.pausedElapsedSeconds + (next.isPaused ? 0 : delta))
            } else {
                next.leftSeconds = max(next.leftSeconds, next.pausedElapsedSeconds + (next.isPaused ? 0 : delta))
            }
            let flipped: BreastSide = targetSide ?? (currentSide == .right ? .left : .right)
            let newSideAccumulated = flipped == .right ? next.rightSeconds : next.leftSeconds
            next.activeSideRaw = flipped.rawValue
            next.pausedElapsedSeconds = newSideAccumulated
            next.timerAnchorUtc = next.isPaused ? now : now.addingTimeInterval(-TimeInterval(newSideAccumulated))
            await activity.update(ActivityContent(state: next, staleDate: nil))
        }
        #else
        _ = (now, targetSide)
        #endif
    }

    static func applySpooledTogglePause(at now: Date) async {
        #if canImport(ActivityKit) && os(iOS)
        for activity in Activity<FeedActivityAttributes>.activities {
            var next = activity.content.state
            if next.isPaused {
                next.isPaused = false
                next.timerAnchorUtc = now.addingTimeInterval(-TimeInterval(max(0, next.pausedElapsedSeconds)))
            } else {
                let elapsed = max(0, Int(now.timeIntervalSince(next.timerAnchorUtc).rounded(.down)))
                next.isPaused = true
                next.pausedElapsedSeconds = elapsed
                next.timerAnchorUtc = now
                if next.activeSide == .right {
                    next.rightSeconds = elapsed
                } else {
                    next.leftSeconds = elapsed
                }
            }
            await activity.update(ActivityContent(state: next, staleDate: nil))
        }
        #else
        _ = now
        #endif
    }
}
