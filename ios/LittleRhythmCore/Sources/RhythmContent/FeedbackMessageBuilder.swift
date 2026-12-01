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

    public static func uxHealthLine(_ totals: UXFrictionTotals, locale: AppLocale) -> String {
        if locale == .srLatn {
            return "- UX zdravlje (14d): poništi \(totals.rapidUndoCount)"
                + " · napušteno \(totals.sheetAbandonCount)"
                + " · brza izmena \(totals.immediateEditCount)"
                + " · dupli dodir \(totals.doubleTapDebounceCount)"
                + " · noć \(totals.nightFrictionCount)"
        }
        return "- UX health (14d): undo \(totals.rapidUndoCount)"
            + " · abandon \(totals.sheetAbandonCount)"
            + " · quick edit \(totals.immediateEditCount)"
            + " · double-tap \(totals.doubleTapDebounceCount)"
            + " · night \(totals.nightFrictionCount)"
    }

    public static func buildMessage(
        topic: FeedbackTopic?,
        userNote: String?,
        includeSummary: Bool,
        summary: AnonymousFeatureSummary,
        locale: AppLocale,
        diagnosticsBundle: String? = nil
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

        if let rawDiagnostics = diagnosticsBundle {
            let trimmedDiagnostics = rawDiagnostics.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmedDiagnostics.isEmpty {
                lines.append("")
                let header =
                    locale == .srLatn
                    ? "Tehnička dijagnostika (bez ličnih podataka):"
                    : "Technical diagnostics (no personal data):"
                lines.append(header)
                lines.append(trimmedDiagnostics)
            }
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
