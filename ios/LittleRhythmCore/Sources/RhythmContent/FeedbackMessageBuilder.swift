import Foundation
import RhythmDomain

/// Formats user-previewed, strictly zero-PII bilingual feedback notes for native iOS sharing.
/// Never includes baby names, timestamps/dates, free-text event notes, or `Dnevna nega` content.
public enum FeedbackMessageBuilder {
    public static func topicTitle(_ topic: FeedbackTopic, locale: AppLocale) -> String {
        switch (topic, locale) {
        case (.confusing, .srLatn): return "Nejasno"
        case (.confusing, .en): return "Confusing"
        case (.idea, .srLatn): return "Ideja"
        case (.idea, .en): return "Idea"
        case (.bug, .srLatn): return "Greška"
        case (.bug, .en): return "Bug"
        case (.calmAndClear, .srLatn): return "Mirno i jasno"
        case (.calmAndClear, .en): return "Calm & clear"
        }
    }

    public static func themeModeTitle(_ theme: ThemePreference, locale: AppLocale) -> String {
        switch (theme, locale) {
        case (.system, .srLatn): return "Sistem"
        case (.system, .en): return "System"
        case (.day, .srLatn): return "Jutarnji lan"
        case (.day, .en): return "Morning Linen"
        case (.night, .srLatn): return "Noćni mir"
        case (.night, .en): return "Night Calm"
        }
    }

    public static func formatAnonymousSummary(
        _ summary: AnonymousFeatureSummary,
        locale: AppLocale
    ) -> String {
        let yes = locale == .srLatn ? "da" : "yes"
        let no = locale == .srLatn ? "ne" : "no"
        func flag(_ value: Bool) -> String { value ? yes : no }

        let header =
            locale == .srLatn
            ? "Anonimni pregled funkcija (bez ličnih podataka):"
            : "Anonymous feature summary (no personal data):"
        let versionLine =
            locale == .srLatn
            ? "- Verzija: \(summary.appVersion)"
            : "- Version: \(summary.appVersion)"
        let localeLine =
            locale == .srLatn
            ? "- Jezik: \(summary.locale.rawValue)"
            : "- Language: \(summary.locale.rawValue)"
        let themeLine =
            locale == .srLatn
            ? "- Tema: \(themeModeTitle(summary.themeMode, locale: locale))"
            : "- Theme: \(themeModeTitle(summary.themeMode, locale: locale))"
        let daysLine =
            locale == .srLatn
            ? "- Aktivni dani: \(summary.activeDaysBucket.rawValue)"
            : "- Active days: \(summary.activeDaysBucket.rawValue)"

        let featureLines: [String]
        if locale == .srLatn {
            featureLines = [
                "- Tajmer dojenja: \(flag(summary.usedNursingTimer))",
                "- Tajmer spavanja: \(flag(summary.usedSleepTimer))",
                "- Aktivnost uživo: \(flag(summary.usedLiveActivity))",
                "- Vidžet na početnom ekranu: \(flag(summary.usedHomeWidget))",
                "- Ritam: \(flag(summary.usedRitam))",
                "- Nauka: \(flag(summary.usedNauka))",
                "- Za smenu: \(flag(summary.usedHandoff))",
                "- Za pregled: \(flag(summary.usedCheckup))",
                "- Rezervna kopija: \(flag(summary.usedBackup))",
            ]
        } else {
            featureLines = [
                "- Nursing timer: \(flag(summary.usedNursingTimer))",
                "- Sleep timer: \(flag(summary.usedSleepTimer))",
                "- Live Activity: \(flag(summary.usedLiveActivity))",
                "- Home widget: \(flag(summary.usedHomeWidget))",
                "- Rhythm: \(flag(summary.usedRitam))",
                "- Science: \(flag(summary.usedNauka))",
                "- Shift Handoff: \(flag(summary.usedHandoff))",
                "- For Checkup: \(flag(summary.usedCheckup))",
                "- Backup: \(flag(summary.usedBackup))",
            ]
        }

        return ([header, versionLine, localeLine, themeLine, daysLine] + featureLines)
            .joined(separator: "\n")
    }

    public static func buildMessage(
        topic: FeedbackTopic?,
        userNote: String?,
        includeSummary: Bool,
        summary: AnonymousFeatureSummary,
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

        if includeSummary {
            lines.append("")
            lines.append(formatAnonymousSummary(summary, locale: locale))
        }

        return lines.joined(separator: "\n")
    }
}
