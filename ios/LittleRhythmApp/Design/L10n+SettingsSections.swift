import Foundation

extension L10n {
    // MARK: - Extracted Settings Sections Copy

    var settingsShowTummyTimeToggle: String {
        pick("Prikaži Vreme na stomaku na Početnoj", "Show Tummy time on Home")
    }
    var settingsAutoNightHoursCaption: String {
        pick(
            "Aktivno kada je Tema podešena na „Sistem“ — prelazi u mirni tamni prikaz tokom noći.",
            "Active when Theme is set to \"System\" — switches to the calm dark palette overnight."
        )
    }
    var settingsFeedAnchorCaption: String {
        pick(
            "Određuje da li se vreme od poslednjeg hranjenja računa od početka ili od kraja podoja.",
            "Controls whether time since last feed counts from the start or the end of nursing."
        )
    }
    var settingsManualTimeStepCaption: String {
        pick(
            "Korak klizača pri ručnom unosu ranijeg vremena.",
            "Slider step size when entering an earlier time manually."
        )
    }
    var backupRestoreMergeHelper: String {
        pick(
            "Zadržava postojeće zapise na telefonu i dodaje zapise iz kopije bez duplikata.",
            "Keeps existing entries on this phone and adds missing backup entries without duplicates."
        )
    }
    var backupRestoreReplaceHelper: String {
        pick(
            "Briše trenutne zapise na ovom telefonu i zamenjuje ih sadržajem izabrane kopije.",
            "Replaces current entries on this phone with the contents of the selected backup."
        )
    }
    var settingsFeedLiveActivityToggle: String {
        pick("Tajmer dojenja na zaključanom ekranu", "Lock Screen nursing timer")
    }
    var settingsLiveActivityDisabledHelper: String {
        pick(
            "Aktivnosti uživo su isključene u Podešavanjima iPhone-a, pa se tajmeri neće pojaviti na zaključanom ekranu.",
            "Live Activities are off in iPhone Settings, so timers won't appear on the Lock Screen."
        )
    }
    var settingsFeedLiveActivityCaption: String {
        pick(
            "Prikazuje samo neutralnu stranu i vreme („Dojenje · Leva“), bez imena bebe i beleški.",
            "Displays only neutral side and elapsed time (\"Nursing · Left\"), without baby nickname or notes."
        )
    }
    var settingsHomeWidgetToggle: String {
        pick("Vidžet poslednjih zapisa na početnom ekranu", "Home Screen latest-records widget")
    }
    var settingsHomeWidgetCaption: String {
        pick(
            "Deli isključivo poslednja vremena, početak spavanja koje traje i današnji broj zapisa (hranjenje, pelena, spavanje) — bez imena bebe, beleški i privatne evidencije nege.",
            "Shares only the latest times, the running sleep's start and today's counts (feed, diaper, sleep) — zero baby name, zero notes, and zero private care items."
        )
    }
    var settingsCaregiverLabelTitle: String {
        pick("Opciono ime osobe koja beleži (do 32 znaka)", "Optional local caregiver label (up to 32 chars)")
    }
    var settingsCaregiverPlaceholder: String { pick("Npr. Mama, Tata", "e.g. Mom, Dad") }
    var settingsDiagnosticsSectionTitle: String {
        pick("Dijagnostika i medicinska pomoć", "Diagnostics & medical help")
    }
    var settingsPrepareDiagnosticsButton: String {
        pick("Pripremi dijagnostički paket (bez ličnih podataka)", "Prepare zero-PII diagnostic bundle")
    }
    var settingsShareDiagnosticsAction: String { pick("Podeli dijagnostiku", "Share diagnostics") }
    var settingsHaloBebaTitle: String { pick("Halo Beba (UNICEF Srbija)", "Halo Beba (UNICEF Serbia)") }
    var settingsCopiedAction: String { pick("Kopirano", "Copied") }
    var settingsCopyAction: String { pick("Kopiraj", "Copy") }
}
