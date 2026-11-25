import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Main-app ActivityKit state updater for Lock Screen & Dynamic Island breastfeeding Live Activities.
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
            let transitioned = FeedLiveActivityTimerState(
                activeSide: next.activeSide,
                isPaused: next.isPaused,
                timerAnchorUtc: next.timerAnchorUtc,
                pausedElapsedSeconds: next.pausedElapsedSeconds,
                leftSeconds: next.leftSeconds,
                rightSeconds: next.rightSeconds
            ).switchingSide(at: now, targetSide: targetSide)
            next.activeSideRaw = transitioned.activeSide.rawValue
            next.isPaused = transitioned.isPaused
            next.timerAnchorUtc = transitioned.timerAnchorUtc
            next.pausedElapsedSeconds = transitioned.pausedElapsedSeconds
            next.leftSeconds = transitioned.leftSeconds
            next.rightSeconds = transitioned.rightSeconds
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
            let transitioned = FeedLiveActivityTimerState(
                activeSide: next.activeSide,
                isPaused: next.isPaused,
                timerAnchorUtc: next.timerAnchorUtc,
                pausedElapsedSeconds: next.pausedElapsedSeconds,
                leftSeconds: next.leftSeconds,
                rightSeconds: next.rightSeconds
            ).togglingPause(at: now)
            next.activeSideRaw = transitioned.activeSide.rawValue
            next.isPaused = transitioned.isPaused
            next.timerAnchorUtc = transitioned.timerAnchorUtc
            next.pausedElapsedSeconds = transitioned.pausedElapsedSeconds
            next.leftSeconds = transitioned.leftSeconds
            next.rightSeconds = transitioned.rightSeconds
            await activity.update(ActivityContent(state: next, staleDate: nil))
        }
        #else
        _ = now
        #endif
    }
}
