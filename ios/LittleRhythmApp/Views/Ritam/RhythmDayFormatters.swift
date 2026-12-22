import Foundation
import LittleRhythmCore

/// One entry of the dial in words. The middle of the ring, the pill above the thumb, the row below and VoiceOver all
/// read from here, so they can never disagree.
struct RhythmEntryWords {
    let kind: String
    let time: String
    let detail: String?
    /// One line without the ring's colours beside it.
    let line: String

    var spoken: String { [kind, time, detail].compactMap(\.self).joined(separator: ", ") }
}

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

    static func sleepSummaryText(for day: RhythmConceptCSnapshot, locale: AppLocale) -> String {
        guard !day.sleepBlocks.isEmpty else { return locale == .srLatn ? "Nema zapisa" : "No records" }
        return SerbianFormatter.formatDuration(seconds: TimeInterval(day.totalSleepMinutes * 60), locale: locale)
    }

    static func sleepBreakdownDetail(for day: RhythmConceptCSnapshot, locale: AppLocale) -> String? {
        guard !day.sleepBlocks.isEmpty else { return nil }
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

    static func entryWords(
        _ entry: RhythmConceptCEventRef, volumeUnit: VolumeUnit, l10n: L10n, timeZone: TimeZone
    ) -> RhythmEntryWords {
        func clock(_ moment: Date) -> String { SerbianFormatter.formatClock24(moment, in: timeZone) }
        switch entry {
        case .sleep(let block) where block.isRunning:
            let since = "\(l10n.ritamSummarySleepingSince) \(clock(block.originalStartUtc))"
            let length = l10n.homeDanasCompactDuration(seconds: block.fullDurationSeconds)
            return RhythmEntryWords(
                kind: l10n.ritamEventSleepTag, time: since,
                detail: "\(l10n.ritamSummaryForDurationPrefix) \(length)", line: "\(since) · \(length)")
        case .sleep(let block):
            let time = "\(clock(block.originalStartUtc))–\(clock(block.originalEndUtc))"
            let length = l10n.ritamCompactMinutes(block.fullDurationMinutes)
            return RhythmEntryWords(
                kind: l10n.ritamEventSleepTag, time: time, detail: length, line: "\(time) · \(length)")
        case .feed(let marker):
            let time = clock(marker.occurredAtUtc)
            let detail = feedMarkerDetail(marker, volumeUnit: volumeUnit, l10n: l10n)
            return RhythmEntryWords(
                kind: l10n.ritamEventFeedTag, time: time, detail: marker.method == nil ? nil : detail,
                line: "\(time) · \(detail)")
        case .diaper(let marker):
            let time = clock(marker.occurredAtUtc)
            let type = marker.diaperType.map { l10n.homeDanasDiaperTypeLabel($0) }
            return RhythmEntryWords(
                kind: l10n.ritamEventDiaperTag, time: time, detail: type,
                line: [time, l10n.ritamLegendDiaper, type].compactMap(\.self).joined(separator: " · "))
        }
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
}
