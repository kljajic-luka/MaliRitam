import Foundation
import LittleRhythmCore

/// Helper formatting rules for notebook presentation.
public enum NotebookFormatting {
    private static let monthsSr = [
        "jan", "feb", "mar", "apr", "maj", "jun",
        "jul", "avg", "sep", "okt", "nov", "dec",
    ]
    private static let monthsEn = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ]

    /// Shows relative freshness only for recent entries (< 48h), leaving multi-day gaps
    /// as calm absolute dates (e.g. "18. nov u 22:14") without stale day counters.
    public static func recentRelativeFreshness(
        for event: BabyEvent,
        now: Date,
        locale: AppLocale,
        feedTimestampAnchor: FeedTimestampAnchor = .start
    ) -> String? {
        let effectiveDate = feedTimestampAnchor.effectiveDate(for: event, now: now)
        return recentRelativeFreshness(for: effectiveDate, now: now, locale: locale)
    }

    public static func recentRelativeFreshness(
        for date: Date,
        now: Date,
        locale: AppLocale
    ) -> String? {
        let elapsed = now.timeIntervalSince(date)
        guard elapsed >= 0 && elapsed < 48 * 3600 else {
            return nil
        }
        return SerbianFormatter.formatRelativeFreshness(
            from: date,
            to: now,
            locale: locale
        )
    }

    public static func formatObservationTimestamp(
        for date: Date,
        enteredUtcOffsetSeconds: Int? = nil,
        now: Date,
        displayTimeZone: TimeZone,
        locale: AppLocale
    ) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = displayTimeZone

        let clock = SerbianFormatter.formatClock24(date, in: displayTimeZone)
        let eventDayStart = calendar.startOfDay(for: date)
        let nowDayStart = calendar.startOfDay(for: now)
        let dayDiff = calendar.dateComponents([.day], from: eventDayStart, to: nowDayStart).day ?? 0
        let eventComps = calendar.dateComponents([.year, .month, .day], from: date)
        let nowYear = calendar.component(.year, from: now)

        var base: String
        switch locale {
        case .srLatn:
            base = formatSerbianDate(dayDiff: dayDiff, eventComps: eventComps, nowYear: nowYear, clock: clock)
        case .en:
            base = formatEnglishDate(dayDiff: dayDiff, eventComps: eventComps, nowYear: nowYear, clock: clock)
        }

        if let enteredUtcOffsetSeconds {
            let displayOffset = displayTimeZone.secondsFromGMT(for: date)
            if enteredUtcOffsetSeconds != displayOffset {
                base += " (\(SerbianFormatter.formatUtcOffset(enteredUtcOffsetSeconds)))"
            }
        }
        return base
    }

    private static func formatSerbianDate(
        dayDiff: Int,
        eventComps: DateComponents,
        nowYear: Int,
        clock: String
    ) -> String {
        if dayDiff == 0 {
            return "danas u \(clock)"
        }
        if dayDiff == 1 {
            return "juče u \(clock)"
        }
        guard let month = eventComps.month, let day = eventComps.day else {
            return clock
        }
        if eventComps.year == nowYear {
            let monthName = monthsSr[max(0, min(11, month - 1))]
            return "\(day). \(monthName) u \(clock)"
        }
        if let year = eventComps.year {
            return String(format: "%02d.%02d.%04d. u %@", day, month, year, clock)
        }
        return clock
    }

    private static func formatEnglishDate(
        dayDiff: Int,
        eventComps: DateComponents,
        nowYear: Int,
        clock: String
    ) -> String {
        if dayDiff == 0 {
            return "today at \(clock)"
        }
        if dayDiff == 1 {
            return "yesterday at \(clock)"
        }
        guard let month = eventComps.month, let day = eventComps.day else {
            return clock
        }
        if eventComps.year == nowYear {
            let monthName = monthsEn[max(0, min(11, month - 1))]
            return "\(monthName) \(day) at \(clock)"
        }
        if let year = eventComps.year {
            return String(format: "%04d-%02d-%02d at %@", year, month, day, clock)
        }
        return clock
    }
}
