import Foundation
import RhythmDomain

/// Privacy-vault builder for `"Ritam Sticker"` and matte `"Ritam Razglednica"` image exports (`ADR-027`).
/// Strictly excludes `Dnevna nega`, free-text notes, raw `birthDateIso`, city/timezone names,
/// and (on `.sticker`) baby nickname.
public enum RitamExportBuilder {
    public static func build(
        day: RhythmDaySummary,
        babyProfile: BabyProfile,
        timeZone: TimeZone,
        locale: AppLocale,
        options: RitamExportOptions
    ) -> RitamExportPayload {
        let solarWindow = SolarEphemerisCache.shared.window(
            for: day.date,
            dateKey: day.dateKey,
            timeZone: timeZone
        )

        let headlineLine = babyProfile.birthDateIso.flatMap { iso in
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: iso,
                now: day.date,
                timeZone: timeZone,
                locale: locale
            )
        }

        let countsLine: String? =
            (options.includeCounts && day.hasAnyRecords)
            ? formatCountsLine(day: day, locale: locale)
            : nil

        let trimmedNickname = babyProfile.nickname?.trimmingCharacters(in: .whitespacesAndNewlines)
        let displayHeader: String? =
            (options.format == .postcard && options.includeNickname && trimmedNickname?.isEmpty == false)
            ? trimmedNickname
            : nil

        let watermarkText = locale == .srLatn ? "mali ritam" : "little rhythm"

        return RitamExportPayload(
            dateKey: day.dateKey,
            format: options.format,
            theme: options.theme,
            sleepArcs: day.sleepArcs,
            feedPoints: day.feedPoints,
            solarWindow: solarWindow,
            headlineLine: headlineLine,
            countsLine: countsLine,
            displayHeader: displayHeader,
            watermarkText: watermarkText,
            hasAnyRecords: day.hasAnyRecords
        )
    }

    private static func formatCountsLine(day: RhythmDaySummary, locale: AppLocale) -> String? {
        var parts: [String] = []

        if day.feedCount > 0 {
            if locale == .srLatn {
                parts.append(
                    SerbianFormatter.formatPlural(
                        count: day.feedCount,
                        one: "podoj",
                        few: "podoja",
                        many: "podoja"
                    )
                )
            } else {
                parts.append(day.feedCount == 1 ? "1 feed" : "\(day.feedCount) feeds")
            }
        }

        let totalSleepMinutes = day.daySleepMinutes + day.nightSleepMinutes
        if totalSleepMinutes > 0 {
            let hours = totalSleepMinutes / 60
            let mins = totalSleepMinutes % 60
            let durationText: String
            if hours == 0 {
                durationText = "\(mins) min"
            } else if mins == 0 {
                durationText = "\(hours) h"
            } else {
                durationText = "\(hours) h \(mins) min"
            }
            parts.append(locale == .srLatn ? "\(durationText) sna" : "\(durationText) sleep")
        }

        guard !parts.isEmpty else { return nil }
        return parts.joined(separator: " · ")
    }
}
