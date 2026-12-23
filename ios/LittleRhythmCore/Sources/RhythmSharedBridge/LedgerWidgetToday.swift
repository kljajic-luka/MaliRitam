import Foundation
import RhythmContent
import RhythmDomain

/// Today's three counts as the widget shows them (Spec §6.6, `ADR-036`).
public struct LedgerWidgetTodayCounts: Equatable, Sendable {
    public let feedCount: Int
    public let diaperCount: Int
    /// Completed sleep today before any running sleep, plus the running sleep's part of today, up to `now`.
    public let sleepSeconds: TimeInterval

    public init(feedCount: Int, diaperCount: Int, sleepSeconds: TimeInterval) {
        self.feedCount = feedCount
        self.diaperCount = diaperCount
        self.sleepSeconds = sleepSeconds
    }

    /// Facts only: a count or a duration, the empty dash for zero (no targets, no judgement).
    public func feedText() -> String { feedCount > 0 ? "\(feedCount)" : LedgerWidgetStamp.empty }
    public func diaperText() -> String { diaperCount > 0 ? "\(diaperCount)" : LedgerWidgetStamp.empty }
    public func sleepText() -> String {
        sleepSeconds >= 60 ? SerbianFormatter.formatCompactDuration(seconds: sleepSeconds) : LedgerWidgetStamp.empty
    }
}

public enum LedgerWidgetToday {
    /// The counts for the viewer's current local day, or `nil` when unknown (no counts yet, or
    /// the clock / time zone moved back before the projection's day).
    /// A later day means nothing was logged since midnight (every log rewrites the projection),
    /// so feeds and diapers are zero and only the running sleep's part of today remains.
    public static func counts(projection: WidgetProjection, now: Date, timeZone: TimeZone) -> LedgerWidgetTodayCounts? {
        guard let start = projection.todayStartUtc else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let today = calendar.startOfDay(for: now)
        guard today >= start else { return nil }
        let isSameDay = today == start
        var sleep = isSameDay ? TimeInterval(max(0, projection.todayCompletedSleepSeconds ?? 0)) : 0
        if let running = projection.activeSleepStartedAtUtc {
            sleep += max(0, now.timeIntervalSince(max(running, today)))
        }
        return LedgerWidgetTodayCounts(
            feedCount: isSameDay ? max(0, projection.todayFeedCount ?? 0) : 0,
            diaperCount: isSameDay ? max(0, projection.todayDiaperCount ?? 0) : 0,
            sleepSeconds: sleep
        )
    }

    /// VoiceOver label for one count ("Hranjenje danas, 6" / "Feed today, no entry").
    public static func spokenCount(label: String, value: String, locale: AppLocale) -> String {
        let today = locale == .srLatn ? "danas" : "today"
        return "\(label) \(today), \(LedgerWidgetStamp.spoken(value, locale: locale))"
    }
}

/// The small widget's sleep-running state: "Spava 0:42" over "od 13:20" (Spec §6.6).
public struct LedgerWidgetSleepRunning: Equatable, Sendable {
    public let headline: String
    public let detail: String
    public let accessibilityLabel: String

    public init(headline: String, detail: String, accessibilityLabel: String) {
        self.headline = headline
        self.detail = detail
        self.accessibilityLabel = accessibilityLabel
    }

    public static func make(
        startedAtUtc: Date,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale,
        isStale: Bool = false
    ) -> LedgerWidgetSleepRunning {
        let clock = SerbianFormatter.formatClock24(startedAtUtc, in: timeZone)
        if isStale {
            switch locale {
            case .srLatn:
                return LedgerWidgetSleepRunning(
                    headline: "Spava od \(clock)",
                    detail: "",
                    accessibilityLabel: "Spava od \(clock)"
                )
            case .en:
                return LedgerWidgetSleepRunning(
                    headline: "Asleep since \(clock)",
                    detail: "",
                    accessibilityLabel: "Asleep since \(clock)"
                )
            }
        }
        let elapsed = max(0, now.timeIntervalSince(startedAtUtc))
        let totalMinutes = Int(elapsed / 60)
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        let short = "\(hours):" + (minutes < 10 ? "0\(minutes)" : "\(minutes)")
        let spoken =
            elapsed < 60
            ? (locale == .srLatn ? "manje od minuta" : "less than a minute")
            : SerbianFormatter.formatDuration(seconds: elapsed, locale: locale)
        switch locale {
        case .srLatn:
            return LedgerWidgetSleepRunning(
                headline: "Spava \(short)", detail: "od \(clock)",
                accessibilityLabel: "Spava \(spoken), od \(clock)"
            )
        case .en:
            return LedgerWidgetSleepRunning(
                headline: "Asleep \(short)", detail: "since \(clock)",
                accessibilityLabel: "Asleep \(spoken), since \(clock)"
            )
        }
    }
}

/// A widget has no Undo, so a second feed or diaper tap within this window is treated as an
/// accidental repeat and skipped (`ADR-036`). Applies only to widget 1-tap logs.
public enum LedgerWidgetQuickLog {
    public static let repeatWindowSeconds: TimeInterval = 60

    public static func isLikelyRepeat(lastLoggedAtUtc: Date?, now: Date) -> Bool {
        guard let lastLoggedAtUtc else { return false }
        let delta = now.timeIntervalSince(lastLoggedAtUtc)
        return delta >= 0 && delta <= repeatWindowSeconds
    }
}
