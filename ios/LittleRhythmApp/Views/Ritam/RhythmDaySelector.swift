import LittleRhythmCore
import SwiftUI

struct RhythmDaySelectorStrip: View {
    let days: [RhythmDaySummary]
    @Binding var selectedDayIndex: Int
    let clampedSelectedIndex: Int
    let palette: NurseryPalette
    let locale: AppLocale
    let now: Date
    let timeZone: TimeZone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: NotebookSpacing.xs) {
                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    Button {
                        if reduceMotion {
                            selectedDayIndex = index
                        } else {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                selectedDayIndex = index
                            }
                        }
                    } label: {
                        Text(RhythmDayFormatters.chipTitle(for: day, timeZone: timeZone, locale: locale))
                            .monospacedDigit()
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: clampedSelectedIndex == index,
                            accent: palette.accent
                        )
                    )
                    .accessibilityLabel(
                        SerbianFormatter.formatDayHeading(
                            for: day.dateKey,
                            now: now,
                            timeZone: timeZone,
                            locale: locale
                        )
                    )
                    .accessibilityAddTraits(clampedSelectedIndex == index ? .isSelected : [])
                }
            }
        }
    }
}

enum RhythmDayFormatters {
    private static func pick(_ serbian: String, _ english: String, locale: AppLocale) -> String {
        locale == .srLatn ? serbian : english
    }

    static func chipTitle(for day: RhythmDaySummary, timeZone: TimeZone, locale: AppLocale) -> String {
        if day.dayIndex == 0 {
            return pick("Danas", "Today", locale: locale)
        }
        if day.dayIndex == 1 {
            return pick("Juče", "Yesterday", locale: locale)
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.day, .month], from: day.date)
        let dayNumber = comps.day ?? 1
        let monthNumber = comps.month ?? 1
        return locale == .srLatn ? "\(dayNumber).\(monthNumber)." : "\(monthNumber)/\(dayNumber)"
    }

    static func chartAxisLabel(for day: RhythmDaySummary, timeZone: TimeZone, locale: AppLocale) -> String {
        if day.dayIndex == 0 {
            return pick("Danas", "Today", locale: locale)
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.day, .month], from: day.date)
        let dayNumber = comps.day ?? 1
        let monthNumber = comps.month ?? 1
        return locale == .srLatn ? "\(dayNumber).\(monthNumber)." : "\(monthNumber)/\(dayNumber)"
    }

    static func sleepSummaryText(for day: RhythmDaySummary, locale: AppLocale) -> String {
        guard !day.sleepArcs.isEmpty else {
            return pick("Nema zapisa", "No records", locale: locale)
        }
        let totalSeconds = TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60)
        return SerbianFormatter.formatDuration(seconds: totalSeconds, locale: locale)
    }

    static func sleepBreakdownDetail(for day: RhythmDaySummary, locale: AppLocale) -> String? {
        guard !day.sleepArcs.isEmpty else { return nil }
        let dayText = SerbianFormatter.formatDuration(
            seconds: TimeInterval(day.daySleepMinutes * 60),
            locale: locale
        )
        let nightText = SerbianFormatter.formatDuration(
            seconds: TimeInterval(day.nightSleepMinutes * 60),
            locale: locale
        )
        return pick("Dan: \(dayText) · Noć: \(nightText)", "Day: \(dayText) · Night: \(nightText)", locale: locale)
    }

    static func feedSummaryText(for day: RhythmDaySummary, locale: AppLocale) -> String {
        guard day.feedCount > 0 else {
            return pick("Nema zapisa", "No records", locale: locale)
        }
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: day.feedCount,
                one: "hranjenje",
                few: "hranjenja",
                many: "hranjenja"
            )
        case .en:
            return day.feedCount == 1 ? "1 feed" : "\(day.feedCount) feeds"
        }
    }

    static func feedVolumeDetail(
        for day: RhythmDaySummary,
        volumeUnit: VolumeUnit,
        locale: AppLocale
    ) -> String? {
        guard day.bottleVolumeMl > 0 else { return nil }
        let formatted = SerbianFormatter.formatVolume(
            ml: day.bottleVolumeMl,
            unit: volumeUnit,
            locale: locale
        )
        return pick("Flašica: \(formatted)", "Bottle: \(formatted)", locale: locale)
    }

    static func diaperSummaryText(for day: RhythmDaySummary, locale: AppLocale) -> String {
        guard day.totalDiapers > 0 else {
            return pick("Nema zapisa", "No records", locale: locale)
        }
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: day.totalDiapers,
                one: "pelena",
                few: "pelene",
                many: "pelena"
            )
        case .en:
            return day.totalDiapers == 1 ? "1 diaper" : "\(day.totalDiapers) diapers"
        }
    }

    static func diaperBreakdownDetail(for day: RhythmDaySummary, locale: AppLocale) -> String? {
        guard day.totalDiapers > 0 else { return nil }
        if day.wetDiapers == 0 && day.dirtyDiapers == 0 {
            return pick("Zabeleženo bez detalja", "Logged without details", locale: locale)
        }
        return pick(
            "Mokre: \(day.wetDiapers) · Prljave: \(day.dirtyDiapers)",
            "Wet: \(day.wetDiapers) · Dirty: \(day.dirtyDiapers)",
            locale: locale
        )
    }
}
