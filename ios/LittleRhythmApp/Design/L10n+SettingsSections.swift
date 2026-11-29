import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - Shift Handoff & Checkup Additions

    public var handoffFeedInProgressLocal: String {
        pick(
            "Dojenje u toku (tajmer aktivan na ovom telefonu)",
            "Feed in progress (local timer running on this phone)"
        )
    }

    public var handoffPrivateCareExcludedNote: String {
        pick(
            "Privatna evidencija nege i beleške se ne dele.",
            "Private care records and notes are never included."
        )
    }

    public var handoffCopyAction: String {
        pick("Kopiraj tekst za smenu", "Copy handoff text")
    }

    public var commonCopiedConfirmation: String {
        pick("Kopirano", "Copied")
    }

    public var commonCopyAction: String {
        pick("Kopiraj", "Copy")
    }

    public func checkupDisplayTimeZoneNote(_ identifier: String) -> String {
        pick(
            "Vremenska zona prikaza: \(identifier).",
            "Display time zone: \(identifier)."
        )
    }

    // MARK: - Settings Sections (Native Grouped iOS List)

    public var settingsSupportSectionTitle: String {
        pick("Podrška i utisci", "Support & feedback")
    }

    public var settingsProfileSectionTitle: String {
        pick("Profil bebe (opciono)", "Baby profile (optional)")
    }

    public var settingsBirthDateToggle: String {
        pick("Unesi datum rođenja (opciono)", "Set birth date (optional)")
    }

    public var settingsBirthDateLabel: String {
        pick("Datum rođenja", "Birth date")
    }

    public var settingsStagePickerLabel: String {
        pick("Razvojna faza (opciono)", "Developmental stage (optional)")
    }

    public var settingsStagePickerFooter: String {
        pick(
            "Pomaže da se u kartici Ritam istakne odgovarajuća razvojna faza sna.",
            "Helps highlight the matching sleep stage inside the Rhythm tab."
        )
    }

    public var settingsStageNotSet: String { pick("Nije izabrano", "Not set") }
    public var settingsStageMonth1: String { pick("1. mesec", "Month 1") }
    public var settingsStageMonths3To4: String { pick("3–4. mesec", "Months 3–4") }
    public var settingsStageMonths8To12: String { pick("8–12. mesec", "Months 8–12") }

    public var settingsFeedingFocusLabel: String {
        pick("Način ishrane (opciono)", "Feeding focus (optional)")
    }

    public var settingsFeedingBreastfeeding: String { pick("Dojenje", "Breastfeeding") }
    public var settingsFeedingFormula: String { pick("Flašica", "Formula") }
    public var settingsFeedingCombo: String { pick("Kombinovano", "Combined") }

    public var settingsVolumeUnitLabel: String {
        pick("Jedinica zapremine", "Volume unit")
    }

    public var settingsProfileSaveAction: String { pick("Sačuvaj profil", "Save profile") }
    public var settingsProfileSavedFeedback: String { pick("Profil je sačuvan", "Profile saved") }

    public var settingsBrainInsightsToggle: String {
        pick("Mikro-uvidi o razvoju mozga na Početnoj", "Brain micro-insights on Home")
    }

    public var settingsTummyTimeToggle: String {
        pick("Prikaži Vreme na stomaku na Početnoj", "Show Tummy time on Home")
    }

    public var settingsFeedLiveActivityToggle: String {
        pick("Tajmer dojenja na zaključanom ekranu", "Lock Screen nursing timer")
    }

    public var settingsFeedLiveActivityCaption: String {
        pick(
            "Prikazuje samo neutralnu stranu i vreme („Dojenje · Leva“), bez imena bebe i beleški.",
            "Displays only neutral side and elapsed time (\"Nursing · Left\"), without baby nickname or notes."
        )
    }

    public var settingsHomeWidgetToggle: String {
        pick("Vidžet poslednjih zapisa na početnom ekranu", "Home Screen latest-records widget")
    }

    public var settingsHomeWidgetCaption: String {
        pick(
            "Deli isključivo 3 poslednja vremena (hranjenje, pelena, spavanje) — bez imena bebe, beleški i privatne evidencije nege.",
            "Shares only 3 latest timestamps (feed, diaper, sleep) — zero baby name, zero notes, and zero private care items."
        )
    }

    public var settingsCaregiverLabel: String {
        pick("Opciono ime osobe koja beleži (do 32 znaka)", "Optional local caregiver label (up to 32 chars)")
    }

    public var settingsCaregiverPlaceholder: String {
        pick("Npr. Mama, Tata", "e.g. Mom, Dad")
    }

    public var settingsNightHelpersSectionTitle: String {
        pick("Noćni unos i prečice", "Night logging & helpers")
    }

    public var settingsSharingBackupSectionTitle: String {
        pick("Razglednica, kopije i uvoz", "Postcard, backups & import")
    }

    public var settingsBackupImportRow: String {
        pick("Rezervna kopija i uvoz", "Backup & import")
    }

    public var settingsPollRowTitle: String {
        pick("Pomozi nam za verziju 2.0 · 20 sekundi", "Help shape version 2.0 · 20 seconds")
    }

    public var settingsPollRowSubtitle: String {
        pick(
            "Kratka spoljna anketa od 2 pitanja (iPhone / Android)",
            "Brief 2-question external poll (iPhone / Android)"
        )
    }

    public var settingsDiagnosticsSectionTitle: String {
        pick("Dijagnostika i medicinska pomoć", "Diagnostics & medical help")
    }

    public var settingsAnonymousSummaryRowTitle: String {
        pick("Kopiraj anonimni sažetak", "Copy anonymous summary")
    }

    public var settingsAnonymousSummaryRowSubtitle: String {
        pick(
            "Zbirni 14-dnevni brojači bez podataka o bebi — ceo tekst se prikazuje pre kopiranja",
            "14-day aggregate counters with zero baby data — shown in full before copying"
        )
    }

    public var settingsAnonymousSummarySheetTitle: String {
        pick("Anonimni sažetak", "Anonymous summary")
    }

    public var settingsAnonymousSummaryNotice: String {
        pick(
            "Ništa ne napušta telefon osim ako ne kopiraš ili ne podeliš ovaj tekst. Bez imena, datuma, beleški i Dnevne nege.",
            "Nothing leaves this phone unless you choose to copy or share this text. Zero names, dates, notes, or daily care logs."
        )
    }

    public var settingsAnonymousSummaryCopyAction: String {
        pick("Kopiraj anonimni sažetak", "Copy anonymous summary")
    }

    public var settingsAnonymousSummaryCopied: String {
        pick("Anonimni sažetak je kopiran", "Anonymous summary copied")
    }

    public var settingsAnonymousSummaryShareAction: String {
        pick("Podeli sažetak", "Share summary")
    }

    public var settingsPrepareDiagnosticsAction: String {
        pick("Pripremi dijagnostički paket (bez ličnih podataka)", "Prepare zero-PII diagnostic bundle")
    }

    public var settingsShareDiagnosticsAction: String {
        pick("Podeli dijagnostiku", "Share diagnostics")
    }

    public var settingsHaloBebaLinkTitle: String {
        pick("Halo Beba (UNICEF Srbija)", "Halo Beba (UNICEF Serbia)")
    }

    public var settingsEraseContinueAction: String {
        pick("Nastavi", "Continue")
    }

    public var settingsEraseFinalTitle: String {
        pick("Potvrdi trajno brisanje", "Confirm permanent erasure")
    }

    public var settingsEraseFinalBody: String {
        pick(
            "Svi zapisi, profil, stavke nege, lokalni brojači i aktivni tajmeri biće trajno obrisani sa ovog telefona.",
            "All records, profile details, care items, local counters, and active timers will be permanently erased from this phone."
        )
    }
}
