import Foundation

/// Pure factual morning summary of last night's recorded sleep/feeds (`ADR-034`, Spec §6.1).
/// Visible strictly during `07:00..<11:00` local time, Day mode only, with no running timers,
/// and only when overnight sleep or feeds were recorded. Excludes `Dnevna nega` by type.
public struct MorningSummary: Equatable, Sendable {
    public static let windowStartHour = 7
    public static let windowEndHour = 11
    public static let nightStartHour = 20
    public static let nightEndHour = 7

    public let wakingsCount: Int
    public let longestSleepSeconds: TimeInterval?
    public let nightFeedCount: Int

    public init(wakingsCount: Int, longestSleepSeconds: TimeInterval?, nightFeedCount: Int) {
        self.wakingsCount = wakingsCount
        self.longestSleepSeconds = longestSleepSeconds
        self.nightFeedCount = nightFeedCount
    }

    public static func build(
        events: [BabyEvent], now: Date, timeZone: TimeZone, resolvedTheme: ResolvedTheme,
        hasActiveTimer: Bool, babyId: UUID? = nil
    ) -> MorningSummary? {
        guard resolvedTheme == .day, !hasActiveTimer else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let localHour = calendar.component(.hour, from: now)
        guard localHour >= windowStartHour && localHour < windowEndHour else { return nil }

        let todayStart = calendar.startOfDay(for: now)
        let yesterday =
            calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart.addingTimeInterval(-86_400)
        let nightStart =
            calendar.date(bySettingHour: nightStartHour, minute: 0, second: 0, of: yesterday)
            ?? yesterday.addingTimeInterval(TimeInterval(nightStartHour) * 3_600)
        let nightEnd =
            calendar.date(bySettingHour: nightEndHour, minute: 0, second: 0, of: todayStart)
            ?? todayStart.addingTimeInterval(TimeInterval(nightEndHour) * 3_600)

        var sleepSpans: [(start: Date, end: Date)] = []
        var nightFeeds = 0
        for event in events where !event.isDeleted && (babyId == nil || event.babyId == babyId) {
            switch event.payload {
            case .sleep(let details):
                let end = min(details.endedAtUtc, now)
                if end > event.occurredAtUtc && end > nightStart && event.occurredAtUtc < nightEnd {
                    sleepSpans.append((start: event.occurredAtUtc, end: end))
                }
            case .feed where event.occurredAtUtc >= nightStart && event.occurredAtUtc < nightEnd:
                nightFeeds += 1
            case .feed, .diaper, .tummyTime:
                break
            }
        }
        let merged = mergeIntervals(sleepSpans)
        let longestSleep = merged.map { $0.end.timeIntervalSince($0.start) }.max()
        guard longestSleep != nil || nightFeeds > 0 else { return nil }
        return MorningSummary(
            wakingsCount: max(0, merged.count - 1), longestSleepSeconds: longestSleep, nightFeedCount: nightFeeds
        )
    }

    private static func mergeIntervals(_ intervals: [(start: Date, end: Date)]) -> [(start: Date, end: Date)] {
        var merged: [(start: Date, end: Date)] = []
        for span in intervals.sorted(by: { $0.start < $1.start }) {
            if let last = merged.last, span.start <= last.end {
                merged[merged.count - 1].end = max(last.end, span.end)
            } else {
                merged.append(span)
            }
        }
        return merged
    }
}
