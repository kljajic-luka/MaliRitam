import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS) && !SWIFT_PLAYGROUNDS
import ActivityKit
#endif

/// Coordinates opt-in Lock Screen Live Activities for an active dual-side nursing timer.
@MainActor
public final class FeedLiveActivityController {
    public init() {}

    public func sync(
        activeFeed: ActiveFeedDraft?,
        preferences: UserPreferences,
        timeZone: TimeZone,
        now: Date = Date(),
        monotonic: MonotonicSample? = nil
    ) async {
        #if canImport(ActivityKit) && os(iOS) && !SWIFT_PLAYGROUNDS
        guard preferences.feedLiveActivityEnabled,
            let draft = activeFeed,
            ActivityAuthorizationInfo().areActivitiesEnabled
        else {
            await endAll()
            return
        }

        let state = FeedActivityAttributes.ContentState.make(
            from: draft,
            locale: preferences.preferredLocale,
            timeZone: timeZone,
            now: now,
            monotonic: monotonic
        )
        let content = ActivityContent(state: state, staleDate: nil)

        var matched = false
        for activity in Activity<FeedActivityAttributes>.activities {
            if activity.attributes.draftId == draft.id {
                matched = true
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }

        if !matched {
            let attributes = FeedActivityAttributes(draftId: draft.id)
            _ = try? Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        }
        #else
        _ = (activeFeed, preferences, timeZone, now, monotonic)
        #endif
    }

    public func endAll() async {
        #if canImport(ActivityKit) && os(iOS) && !SWIFT_PLAYGROUNDS
        for activity in Activity<FeedActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
