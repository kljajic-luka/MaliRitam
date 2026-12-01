import Foundation
import LittleRhythmCore

/// Shared localized formatters for Ritam Concept C strip rows, center summaries,
/// selected-day breakdowns, and chronological segment sheets.
enum RhythmDayFormatters {
    private static let shortWeekdaysSr = ["Ned", "Pon", "Uto", "Sre", "Čet", "Pet", "Sub"]
    private static let shortWeekdaysEn = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"]

    static func formatMinuteClock(_ minute: Double) -> String {
        let clamped = min(1440, max(0, Int(minute.rounded())))
        if clamped == 1440 { return "24:00" }
        return String(format: "%02d:%02d", clamped / 60, clamped % 60)
    }

    static func stripRowLabel(for date: Date, dayIndex: Int, timeZone: TimeZone, locale: AppLocale) -> String {
        if dayIndex == 0 { return locale == .srLatn ? "Danas" : "Today" }
        if dayIndex == 1 { return locale == .srLatn ? "Juče" : "Yesterday" }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.weekday, .day], from: date)
        let weekdayIdx = max(0, min(6, (comps.weekday ?? 1) - 1))
        let dayNum = comps.day ?? 1
        if locale == .srLatn {
            return "\(shortWeekdaysSr[weekdayIdx]) \(dayNum)."
        }
        return "\(shortWeekdaysEn[weekdayIdx]) \(dayNum)"
    }

    static func chipTitle(for day: RhythmDaySummary, timeZone: TimeZone, locale: AppLocale) -> String {
        stripRowLabel(for: day.date, dayIndex: day.dayIndex, timeZone: timeZone, locale: locale)
    }

    static func sleepSummaryText(for day: RhythmDaySummary, locale: AppLocale) -> String {
        guard !day.sleepArcs.isEmpty else { return locale == .srLatn ? "Nema zapisa" : "No records" }
        let totalSeconds = TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60)
        return SerbianFormatter.formatDuration(seconds: totalSeconds, locale: locale)
    }

    static func sleepBreakdownDetail(for day: RhythmDaySummary, locale: AppLocale) -> String? {
        guard !day.sleepArcs.isEmpty else { return nil }
        let dayText = SerbianFormatter.formatDuration(seconds: TimeInterval(day.daySleepMinutes * 60), locale: locale)
        let nightText = SerbianFormatter.formatDuration(
            seconds: TimeInterval(day.nightSleepMinutes * 60), locale: locale
        )
        return locale == .srLatn ? "Dan: \(dayText) · Noć: \(nightText)" : "Day: \(dayText) · Night: \(nightText)"
    }

    static func feedSummaryText(for day: RhythmDaySummary, locale: AppLocale) -> String {
        guard day.feedCount > 0 else { return locale == .srLatn ? "Nema zapisa" : "No records" }
        if locale == .srLatn {
            return SerbianFormatter.formatPlural(
                count: day.feedCount, one: "hranjenje", few: "hranjenja", many: "hranjenja"
            )
        }
        return day.feedCount == 1 ? "1 feed" : "\(day.feedCount) feeds"
    }

    static func feedVolumeDetail(for day: RhythmDaySummary, volumeUnit: VolumeUnit, locale: AppLocale) -> String? {
        guard day.bottleVolumeMl > 0 else { return nil }
        let formatted = SerbianFormatter.formatVolume(ml: day.bottleVolumeMl, unit: volumeUnit, locale: locale)
        return locale == .srLatn ? "Flašica: \(formatted)" : "Bottle: \(formatted)"
    }

    static func diaperSummaryText(for day: RhythmDaySummary, locale: AppLocale) -> String {
        guard day.totalDiapers > 0 else { return locale == .srLatn ? "Nema zapisa" : "No records" }
        if locale == .srLatn {
            return SerbianFormatter.formatPlural(count: day.totalDiapers, one: "pelena", few: "pelene", many: "pelena")
        }
        return day.totalDiapers == 1 ? "1 diaper" : "\(day.totalDiapers) diapers"
    }

    static func diaperBreakdownDetail(for day: RhythmDaySummary, locale: AppLocale) -> String? {
        guard day.totalDiapers > 0 else { return nil }
        if day.wetDiapers == 0 && day.dirtyDiapers == 0 {
            return locale == .srLatn ? "Zabeleženo bez detalja" : "Logged without details"
        }
        return locale == .srLatn
            ? "Mokre: \(day.wetDiapers) · Prljave: \(day.dirtyDiapers)"
            : "Wet: \(day.wetDiapers) · Dirty: \(day.dirtyDiapers)"
    }

    static func feedMarkerDetail(
        _ marker: RhythmConceptCFeedMarker,
        volumeUnit: VolumeUnit,
        l10n: L10n
    ) -> String {
        switch marker.method {
        case .breast:
            if let side = marker.breastSide {
                return "\(l10n.feedMethodBreast) · \(l10n.homeDanasSideDetail(side))"
            }
            return l10n.feedMethodBreast
        case .bottle:
            if let volumeMl = marker.volumeMl, volumeMl > 0 {
                let vol = SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale)
                return "\(l10n.feedMethodBottle) · \(vol)"
            }
            return l10n.feedMethodBottle
        case nil:
            return l10n.actionFeed
        }
    }

    static func diaperMarkerDetail(_ marker: RhythmConceptCDiaperMarker, l10n: L10n) -> String {
        guard let type = marker.diaperType else { return l10n.actionDiaper }
        return l10n.homeDanasDiaperTypeLabel(type)
    }
}
