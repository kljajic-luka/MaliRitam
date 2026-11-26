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
}
