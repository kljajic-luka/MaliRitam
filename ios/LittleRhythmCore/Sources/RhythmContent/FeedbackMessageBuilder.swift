import Foundation
import RhythmDomain

/// Formats user-previewed, strictly zero-PII bilingual feedback notes for native iOS sharing.
/// Never includes baby names, timestamps/dates, free-text event notes, or `Dnevna nega` content.
public enum FeedbackMessageBuilder {
    public static func topicTitle(_ topic: FeedbackTopic, locale: AppLocale) -> String {
        switch topic {
        case .confusing:
            return locale == .srLatn ? "Nejasno" : "Confusing"
        case .idea:
            return locale == .srLatn ? "Ideja" : "Idea"
        case .bug:
            return locale == .srLatn ? "Greška" : "Bug"
        case .calmAndClear:
            return locale == .srLatn ? "Mirno i jasno" : "Calm & clear"
        }
    }

    public static func themeModeTitle(_ theme: ThemePreference, locale: AppLocale) -> String {
        switch theme {
        case .system:
            return locale == .srLatn ? "Sistem" : "System"
        case .day:
            return locale == .srLatn ? "Jutarnji lan" : "Morning Linen"
        case .night:
            return locale == .srLatn ? "Noćni mir" : "Night Calm"
        }
    }

    public static func resolvedThemeTitle(_ theme: ResolvedTheme, locale: AppLocale) -> String {
        switch theme {
        case .day:
            return locale == .srLatn ? "Dan (Jutarnji lan)" : "Day (Morning Linen)"
        case .night:
            return locale == .srLatn ? "Noć (Noćni mir)" : "Night (Night Calm)"
        }
    }

    public static func formatDeviceFooter(
        _ footer: FeedbackDeviceFooter,
        locale: AppLocale
    ) -> String {
        let isSerbian = locale == .srLatn
        let reduceMotionValue =
            isSerbian
            ? (footer.reduceMotionEnabled ? "uključeno" : "isključeno")
            : (footer.reduceMotionEnabled ? "on" : "off")
        let themeValue = resolvedThemeTitle(footer.resolvedTheme, locale: locale)

        return [
            isSerbian
                ? "Podaci o uređaju (bez podataka o bebi):"
                : "Device details (no baby data):",
            isSerbian ? "- Aplikacija: \(footer.appVersionBuild)" : "- App: \(footer.appVersionBuild)",
            isSerbian ? "- iOS: \(footer.iosVersion)" : "- iOS: \(footer.iosVersion)",
            isSerbian ? "- Model: \(footer.deviceModel)" : "- Model: \(footer.deviceModel)",
            isSerbian
                ? "- Veličina teksta: \(footer.dynamicTypeSize)"
                : "- Dynamic Type: \(footer.dynamicTypeSize)",
            isSerbian
                ? "- Smanjeni pokreti: \(reduceMotionValue)"
                : "- Reduce Motion: \(reduceMotionValue)",
            isSerbian ? "- Prikaz: \(themeValue)" : "- Appearance: \(themeValue)",
        ].joined(separator: "\n")
    }

    public static func formatAnonymousSummary(
        _ summary: AnonymousFeatureSummary,
        locale: AppLocale
    ) -> String {
        let isSerbian = locale == .srLatn
        let headerLines = [
            isSerbian
                ? "Anonimni pregled funkcija (bez ličnih podataka):"
                : "Anonymous feature summary (no personal data):",
            isSerbian ? "- Verzija: \(summary.appVersion)" : "- Version: \(summary.appVersion)",
            isSerbian ? "- Jezik: \(summary.locale.rawValue)" : "- Language: \(summary.locale.rawValue)",
            isSerbian
                ? "- Tema: \(themeModeTitle(summary.themeMode, locale: locale))"
                : "- Theme: \(themeModeTitle(summary.themeMode, locale: locale))",
            isSerbian
                ? "- Aktivni dani: \(summary.activeDaysBucket.rawValue)"
                : "- Active days: \(summary.activeDaysBucket.rawValue)",
        ]
        let uxLine = uxHealthLine(summary.uxFriction, locale: locale)
        return (headerLines + featureFlagLines(summary, locale: locale) + [uxLine]).joined(separator: "\n")
    }

    public static func formatStandaloneAnonymousSummary(
        _ summary: AnonymousFeatureSummary,
        deviceFooter: FeedbackDeviceFooter? = nil,
        locale: AppLocale
    ) -> String {
        var blocks = [formatAnonymousSummary(summary, locale: locale)]
        if let deviceFooter {
            blocks.append(formatDeviceFooter(deviceFooter, locale: locale))
        }
        return blocks.joined(separator: "\n\n")
    }

    public static func uxHealthLine(_ totals: UXFrictionTotals, locale: AppLocale) -> String {
        if locale == .srLatn {
            return "- UX zdravlje (14d): poništi \(totals.rapidUndoCount)"
                + " · napušteno \(totals.sheetAbandonCount)"
                + " · brza izmena \(totals.immediateEditCount)"
                + " · dupli dodir \(totals.doubleTapDebounceCount)"
                + " · dan \(totals.dayFrictionCount) / noć \(totals.nightFrictionCount)"
        }
        return "- UX health (14d): undo \(totals.rapidUndoCount)"
            + " · abandon \(totals.sheetAbandonCount)"
            + " · quick edit \(totals.immediateEditCount)"
            + " · double-tap \(totals.doubleTapDebounceCount)"
            + " · day \(totals.dayFrictionCount) / night \(totals.nightFrictionCount)"
    }

    public static func buildMessage(
        topic: FeedbackTopic?,
        userNote: String?,
        includeSummary: Bool,
        summary: AnonymousFeatureSummary,
        includeDeviceFooter: Bool = false,
        deviceFooter: FeedbackDeviceFooter? = nil,
        locale: AppLocale
    ) -> String {
        var lines: [String] = [
            locale == .srLatn ? "Mali Ritam — utisak" : "Little Rhythm — feedback"
        ]

        if let topic {
            let label = locale == .srLatn ? "Tema" : "Topic"
            lines.append("\(label): \(topicTitle(topic, locale: locale))")
        }

        if let rawNote = userNote {
            let trimmed = rawNote.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty {
                let label = locale == .srLatn ? "Poruka" : "Note"
                lines.append("\(label): \(trimmed)")
            }
        }

        if includeDeviceFooter, let deviceFooter {
            lines.append("")
            lines.append(formatDeviceFooter(deviceFooter, locale: locale))
        }

        if includeSummary {
            lines.append("")
            lines.append(formatAnonymousSummary(summary, locale: locale))
        }

        return lines.joined(separator: "\n")
    }

    private static func featureFlagLines(
        _ summary: AnonymousFeatureSummary,
        locale: AppLocale
    ) -> [String] {
        let isSerbian = locale == .srLatn
        let yesLabel = isSerbian ? "da" : "yes"
        let noLabel = isSerbian ? "ne" : "no"
        func label(_ value: Bool) -> String { value ? yesLabel : noLabel }

        let entries: [(String, Bool)] =
            isSerbian
            ? [
                ("Tajmer dojenja", summary.usedNursingTimer),
                ("Tajmer spavanja", summary.usedSleepTimer),
                ("Aktivnost uživo", summary.usedLiveActivity),
                ("Vidžet na početnom ekranu", summary.usedHomeWidget),
                ("Ritam", summary.usedRitam),
                ("Nauka", summary.usedNauka),
                ("Za smenu", summary.usedHandoff),
                ("Za pregled", summary.usedCheckup),
                ("Rezervna kopija", summary.usedBackup),
            ]
            : [
                ("Nursing timer", summary.usedNursingTimer),
                ("Sleep timer", summary.usedSleepTimer),
                ("Live Activity", summary.usedLiveActivity),
                ("Home widget", summary.usedHomeWidget),
                ("Rhythm", summary.usedRitam),
                ("Science", summary.usedNauka),
                ("Shift Handoff", summary.usedHandoff),
                ("For Checkup", summary.usedCheckup),
                ("Backup", summary.usedBackup),
            ]

        return entries.map { "- \($0.0): \(label($0.1))" }
    }
}
