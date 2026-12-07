import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Coordinates opt-in Lock Screen Live Activities for an active dual-side nursing timer.
@MainActor
public final class FeedLiveActivityController {
    #if canImport(ActivityKit) && os(iOS)
    private let client: any LiveActivityClient<FeedActivityAttributes>

    init(client: (any LiveActivityClient<FeedActivityAttributes>)? = nil) {
        self.client = client ?? SystemLiveActivityClient<FeedActivityAttributes>()
    }

    public convenience init() {
        self.init(client: nil)
    }
    #else
    public init() {}
    #endif

    public func sync(
        activeFeed: ActiveFeedDraft?,
        preferences: UserPreferences,
        timeZone: TimeZone,
        now: Date = Date(),
        monotonic: MonotonicSample? = nil
    ) async {
        #if canImport(ActivityKit) && os(iOS)
        guard preferences.feedLiveActivityEnabled,
            let draft = activeFeed,
            client.areActivitiesEnabled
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
        for activity in client.activities {
            if activity.attributes.draftId == draft.id {
                matched = true
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }

        if !matched {
            let attributes = FeedActivityAttributes(draftId: draft.id)
            _ = try? client.request(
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
        #if canImport(ActivityKit) && os(iOS)
        for activity in client.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
