import Foundation
import LittleRhythmCore

#if canImport(ActivityKit) && os(iOS) && !SWIFT_PLAYGROUNDS
import ActivityKit
#endif

/// Coordinates opt-in Lock Screen Live Activities for an active sleep timer.
@MainActor
public final class SleepLiveActivityController {
    public init() {}

    public func sync(
        activeSleep: ActiveSleepDraft?,
        preferences: UserPreferences,
        timeZone: TimeZone,
        now: Date = Date(),
        monotonic: MonotonicSample? = nil
    ) async {
        #if canImport(ActivityKit) && os(iOS) && !SWIFT_PLAYGROUNDS
        guard preferences.sleepLiveActivityEnabled,
            let draft = activeSleep,
            ActivityAuthorizationInfo().areActivitiesEnabled
        else {
            await endAll()
            return
        }

        let elapsed = draft.elapsedSeconds(at: now, monotonic: monotonic)
        let timerAnchor = now.addingTimeInterval(-elapsed)
        let clockText = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)
        let state = SleepActivityAttributes.ContentState(
            startedAtUtc: timerAnchor,
            startedClockText: clockText,
            localeRaw: preferences.preferredLocale.rawValue
        )
        let content = ActivityContent(state: state, staleDate: nil)

        var matched = false
        for activity in Activity<SleepActivityAttributes>.activities {
            if activity.attributes.draftId == draft.id {
                matched = true
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }

        if !matched {
            let attributes = SleepActivityAttributes(draftId: draft.id)
            _ = try? Activity.request(
                attributes: attributes,
                content: content,
                pushType: nil
            )
        }
        #else
        _ = (activeSleep, preferences, timeZone, now, monotonic)
        #endif
    }

    public func endAll() async {
        #if canImport(ActivityKit) && os(iOS) && !SWIFT_PLAYGROUNDS
        for activity in Activity<SleepActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        #endif
    }
}
