import Foundation
import LittleRhythmCore

extension AppStore {
    /// Pure observational "Danas" summary mapped from store state via the injected clock.
    public var homeDanasSummary: HomeDanasSummary {
        HomeDanasSummary.build(
            home: home,
            events: history,
            clock: clock,
            babyId: preferences.activeBabyId,
            feedTimestampAnchor: preferences.feedTimestampAnchor
        )
    }

    /// Pure observational "Danas" summary using an explicitly injected `Calendar`.
    public func homeDanasSummary(calendar: Calendar) -> HomeDanasSummary {
        HomeDanasSummary.build(
            home: home,
            events: history,
            clock: clock,
            calendar: calendar,
            babyId: preferences.activeBabyId,
            feedTimestampAnchor: preferences.feedTimestampAnchor
        )
    }

    /// Pure morning bubble summary (`07:00..<11:00`, Day only, hidden while a timer runs or without night data).
    public func morningSummary(resolvedTheme: ResolvedTheme) -> MorningSummary? {
        MorningSummary.build(
            events: history,
            now: clock.now,
            timeZone: clock.timeZone,
            resolvedTheme: resolvedTheme,
            hasActiveTimer: home.activeSleep != nil || home.activeFeed != nil,
            babyId: preferences.activeBabyId
        )
    }
}
