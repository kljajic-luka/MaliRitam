import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - History

    public var filterAll: String { pick("Sve", "All") }
    public var historyFilterSleep: String { pick("San", "Sleep") }
    public var historyFilterDiapers: String { pick("Pelene", "Diapers") }
    public var historyEmptyTitle: String { pick("Još nema zapisa", "No entries yet") }
    public var historyEmpty: String {
        pick(
            "Još nema sačuvanih zapisa. Dodaj prvi kada ti zatreba.",
            "No saved records yet. Add one whenever it helps."
        )
    }
    public var historyEmptyFilteredTitle: String {
        pick("Nema zapisa za ovaj filter", "No entries for this filter")
    }
    public var historyEmptyFiltered: String {
        pick("Nema zapisa u ovoj kategoriji.", "No records in this category.")
    }
    public var historyEmptyCareTitle: String {
        pick("Lična evidencija je prazna", "Private care log is empty")
    }
    public var historyEmptyCareBody: String {
        pick(
            "Još nema zabeleženih stavki u ličnoj evidenciji.",
            "No entries recorded in your private care log yet."
        )
    }
    public var historyShowAllFilterAction: String { pick("Prikaži sve", "Show all") }
    public var historyRowActionsLabel: String { pick("Opcije zapisa", "Entry actions") }
    public var historyDeleteConfirmTitle: String { pick("Obrisati zapis?", "Delete entry?") }
    public var historyDeleteConfirmMessage: String {
        pick(
            "Zapis možeš odmah da vratiš jednim dodirom posle brisanja.",
            "You can undo this immediately with one tap after deleting."
        )
    }
    public var historyManageCareAction: String { pick("Upravljaj negom", "Manage care") }
    public var historyEmptyDayPlaceholder: String { "—" }
    public var historyEmptyDayAccessibilityLabel: String {
        pick("Nema zabeleženih unosa za ovaj dan", "No entries logged for this day")
    }
    public var historyCarePrivateBadge: String { pick("Privatno", "Private") }
    public var historyCareArchivedBadge: String { pick("Arhivirano", "Archived") }
    public var historyCareVerbGiving: String { pick("Davanje", "Given") }
    public var historyCareVerbApplying: String { pick("Nanošenje", "Applied") }
    public var settingsImportCSVTitle: String {
        pick("Uvezi zapise iz Nara / Huckleberry CSV", "Import logs from Nara / Huckleberry CSV")
    }

    // MARK: - Shift Handoff ("Za smenu")

    public var handoffNoRecord: String { pick("Nema zapisa", "No record yet") }
    public var handoffDisclaimer: String {
        pick(
            "Ovo su samo zabeleženi unosi, ne ceo pregled dana.",
            "These are recorded observations only, not a complete daily record."
        )
    }
    public var handoffRecentTitle: String {
        pick("Poslednji unosi (do 3 u poslednja 24 sata)", "Recent entries (up to 3 in last 24h)")
    }
    public var handoffNoRecent24h: String {
        pick("Nema zabeleženih unosa u poslednja 24 sata.", "No entries recorded in the last 24 hours.")
    }
    public var handoffIncludeNicknameLabel: String {
        pick("Uključi nadimak bebe u tekst za deljenje", "Include baby nickname in shared text")
    }
    public var handoffShareAction: String { pick("Podeli tekst za smenu", "Share handoff text") }
    public var handoffEmptyMessage: String {
        pick(
            "Još nema zabeleženih unosa za smenu. Dodaj prvi zapis na Početnoj.",
            "No entries recorded for a handoff yet. Log your first entry on Home."
        )
    }

    // MARK: - Checkup ("Za pregled")

    public var checkupRange24h: String { pick("Poslednja 24 sata", "Last 24 hours") }
    public var checkupRange3d: String { pick("Poslednja 3 dana", "Last 3 days") }
    public var checkupDisclaimer: String {
        pick(
            "Prikaz sadrži samo ono što je zabeleženo.",
            "This view shows only what was recorded."
        )
    }
    public var checkupEmpty: String {
        pick(
            "Nema zabeleženih unosa u izabranom periodu.",
            "No entries recorded in the selected period."
        )
    }
    public var checkupExportCsvAction: String { pick("Pripremi CSV za pregled", "Prepare CSV for checkup") }
    public var checkupShowLast3DaysAction: String { pick("Prikaži poslednja 3 dana", "Show last 3 days") }

    // MARK: - Settings ("Podešavanja") & Privacy Shield

    public var settingsAppearanceSection: String { pick("Izgled i ritam noći", "Appearance & night calm") }
    public var settingsThemeLabel: String { pick("Tema", "Theme") }
    public var settingsThemeSystem: String { pick("Sistem", "System") }
    public var settingsAutoNightHours: String {
        pick("Automatski noćni mir (21:00–06:29)", "Auto Night Calm (21:00–06:29)")
    }
    public var settingsLanguageSection: String { pick("Jezik", "Language") }
    public var settingsLanguageLabel: String { pick("Jezik prikaza", "Display language") }
    public var settingsComfortSection: String { pick("Udobnost i privatnost", "Comfort & privacy") }
    public var settingsHapticsToggle: String { pick("Taktilni odziv", "Tactile feedback") }
    public var settingsNightHelpersTitle: String {
        pick("Pomoćnici u 3 ujutru (vidžet i Siri)", "3 a.m. helpers (Widget & Siri)")
    }
    public var settingsFeedAnchorTitle: String {
        pick("Računanje vremena podoja", "Feed timing anchor")
    }
    public var settingsFeedAnchorStart: String { pick("Od početka", "From start") }
    public var settingsFeedAnchorEnd: String { pick("Od kraja", "From end") }
    public var settingsManualTimeStepTitle: String {
        pick("Korak ručnog unosa vremena", "Manual time step")
    }
    public var settingsMomNotesToggle: String { pick("Nežne poruke podrške za mamu", "Gentle support notes for mom") }
    public var settingsLiveActivityToggle: String {
        pick("Tajmer spavanja na zaključanom ekranu", "Lock Screen sleep timer")
    }
    public var settingsLiveActivityCaption: String {
        pick(
            """
            Opciona aktivnost uživo prikazuje samo neutralni tekst „Spavanje · od HH:mm“, \
            bez imena bebe i detalja hranjenja ili pelena.
            """,
            """
            Optional Live Activity displays only neutral text "Sleep · since HH:mm", \
            without baby nickname or feed/diaper details.
            """
        )
    }
    public var settingsNicknameLabel: String {
        pick("Opcioni nadimak bebe (do 32 znaka)", "Optional baby nickname (up to 32 chars)")
    }
    public var settingsNicknamePlaceholder: String { pick("Npr. Sunce", "e.g. Little Star") }
    public var settingsExportSection: String { pick("Izvoz i sigurnost podataka", "Export & data safety") }
    public var settingsExportCsvButton: String { pick("Izvezi sve zapise kao CSV", "Export all records as CSV") }
    public var settingsExportReadyTitle: String { pick("CSV datoteka je spremna", "CSV file is ready") }
    public var settingsShareCsvButton: String { pick("Podeli ili sačuvaj CSV", "Share or save CSV") }
    public var settingsCsvWarning: String {
        locale.localizedCopy(
            "settings.backupWarning",
            fallback: pick(
                """
                Zapisi ulaze u šifrovanu iCloud ili računarsku rezervnu kopiju tvog iPhone-a. \
                Za dodatnu sigurnost možeš u bilo kom trenutku da izvezeš šifrovanu kopiju ili CSV.
                """,
                """
                Records are included in your iPhone's encrypted iCloud or computer backup. \
                For an extra copy, you can export an encrypted backup or CSV anytime.
                """
            )
        )
    }
    public var healthDisclaimer: String {
        pick(
            """
            Aplikacija čuva zapise, ali ne procenjuje zdravlje bebe. Ako te nešto brine, \
            obrati se pedijatru ili patronažnoj sestri.
            """,
            """
            This app stores your notes and does not evaluate your baby's health. If anything \
            concerns you, contact a pediatrician or visiting nurse.
            """
        )
    }
    public var settingsLegalSection: String { pick("Privatnost i uslovi", "Privacy & terms") }
    public var settingsPrivacyPolicyLink: String { pick("Politika privatnosti", "Privacy Policy") }
    public var settingsTermsOfUseLink: String { pick("Uslovi korišćenja", "Terms of Use") }
    public var settingsDangerSection: String { pick("Brisanje lokalnih podataka", "Local data removal") }
    public var settingsEraseButton: String { pick("Obriši sve podatke", "Erase all data") }
    public var settingsEraseConfirmTitle: String {
        pick("Obrisati sve lokalne zapise?", "Erase all local records?")
    }
    public var settingsEraseConfirmBody: String {
        pick(
            """
            Ova radnja trajno briše sve zabeležene unose, aktivni tajmer, podešavanja i \
            privremene CSV datoteke sa ovog telefona.
            """,
            """
            This permanently removes all logged entries, any running timer, preferences, and \
            temporary CSV files from this phone.
            """
        )
    }
    public var settingsEraseConfirmAction: String { pick("Trajno obriši sve", "Permanently erase all") }

    public var privacyShieldSubtitle: String {
        pick("Lokalni zapisi su zaštićeni", "Local records are protected")
    }

    public func lastBackupStatusText(date: Date?, timeZone: TimeZone) -> String {
        guard let date else {
            return pick(
                "Poslednja pripremljena kopija: Još nije pripremljena",
                "Last prepared backup: Not prepared yet"
            )
        }
        let formatted = date.formatted(
            Date.FormatStyle(
                date: .abbreviated,
                time: .shortened,
                locale: Locale(identifier: locale == .srLatn ? "sr_Latn_RS" : "en_US"),
                calendar: Calendar(identifier: .gregorian),
                timeZone: timeZone
            )
        )
        return pick(
            "Poslednja pripremljena kopija: \(formatted)",
            "Last prepared backup: \(formatted)"
        )
    }

    public var backupTransferReminder: String {
        locale.localizedCopy(
            "backup.transferReminder",
            fallback: pick(
                "Zapisi se prenose kroz tvoju šifrovanu iPhone rezervnu kopiju, a šifrovani izvoz čuva dodatnu prenosivu kopiju.",
                "Records transfer with your encrypted iPhone backup, and an encrypted export keeps an extra portable copy."
            )
        )
    }

    public var homeBackupReminderTitle: String {
        locale.localizedCopy(
            "home.backupReminder.title",
            fallback: pick("Dodatna šifrovana kopija", "Extra encrypted copy")
        )
    }

    public var homeBackupReminderBody: String {
        locale.localizedCopy(
            "home.backupReminder.body",
            fallback: pick(
                "Zapisi su već deo rezervne kopije tvog iPhone-a. Kad ti bude zgodno, možeš da sačuvaš i svoju šifrovanu datoteku.",
                "Your records are already part of your iPhone backup. Whenever it suits you, you can also save an encrypted file."
            )
        )
    }

    public var homeBackupReminderOpenAction: String {
        locale.localizedCopy(
            "home.backupReminder.open",
            fallback: pick("Pripremi kopiju", "Prepare backup")
        )
    }

    public var homeBackupReminderDismissAction: String {
        locale.localizedCopy(
            "home.backupReminder.dismiss",
            fallback: pick("Kasnije", "Not now")
        )
    }

    public var backupPreparingStatus: String {
        pick("Priprema šifrovane kopije...", "Preparing encrypted backup...")
    }

    public var backupImportingStatus: String {
        pick("Obrada rezervne kopije...", "Processing backup...")
    }

    // MARK: - Family Postcard ("Dnevna razglednica")

    public var postcardPreviewTitle: String {
        pick("Pregled poruke za poslednja 24 sata", "Last 24 hours message preview")
    }

    public var postcardPrivacyNote: String {
        pick(
            "Poruka prikazuje samo zabeležene unose iz poslednja 24 sata, bez privatne evidencije nege i bez procena.",
            "This message includes only recorded observations from the last 24 hours, excluding private care logs and any assessments."
        )
    }

    public var postcardCopiedConfirmation: String {
        pick("Kopirano u privremenu memoriju", "Copied to clipboard")
    }

    public var postcardCopyAction: String {
        pick("Kopiraj poruku", "Copy message")
    }

    public var postcardShareAction: String {
        pick("Podeli razglednicu", "Share postcard")
    }

    public var postcardFormatPickerLabel: String {
        pick("Format deljenja", "Share format")
    }
    public var postcardFormatSticker: String { pick("Stiker", "Sticker") }
    public var postcardFormatPostcard: String { pick("Razglednica", "Postcard") }
    public var postcardFormatText: String { pick("Tekst", "Text") }
    public var postcardThemePreviewTitle: String { pick("Pozadina prikaza", "Preview theme") }
    public var postcardThemeNightChip: String { pick("Noć", "Night") }
    public var postcardThemePaperChip: String { pick("Papir", "Paper") }
    public var postcardShowCountsLabel: String { pick("Prikaži brojeve", "Show counts") }
    public var postcardVisualEmptyNote: String {
        pick("Zabeleži prvi unos da napraviš karticu ritma.", "Log your first entry to create a rhythm card.")
    }
    public var postcardVisualPrivacyNote: String {
        pick(
            "Slika sadrži samo lukove sna, podoje i astronomski obod bez beleški i bez privatne evidencije nege.",
            "Image includes only sleep arcs, feeds, and solar twilight rim without notes or private care logs."
        )
    }
    public var postcardShareStickerAction: String { pick("Podeli stiker", "Share sticker") }
    public var postcardCopyStickerAction: String { pick("Kopiraj providni PNG", "Copy transparent PNG") }
    public var postcardCopyImageAction: String { pick("Kopiraj sliku", "Copy image") }

    // MARK: - Magnetic Backfill Scrubber (CRAFT-008)

    public var scrubberOlderDateAction: String { pick("Stariji datum i vreme…", "Older date & time…") }
    public var scrubberHideOlderDateAction: String { pick("Sakrij stariji datum", "Hide older date") }
    public var scrubberYesterdayPrefix: String { pick("juče", "yesterday") }
    public var scrubberAccessibilityLabel: String { pick("Klizač ranijeg vremena", "Earlier time scrubber") }

    public func scrubberQuickChipLabel(_ minutes: Int) -> String {
        minutes == 0 ? offsetNow : "-\(minutes)m"
    }

    // MARK: - Night polish (FD #25): dark source card instead of a bright Safari jump at night

    /// Proofreader flag `nightSource.safariNote`.
    public var nightSourceSafariNote: String {
        pick("Stranica se otvara u Safariju i može biti svetla.", "The page opens in Safari and may be bright.")
    }
    /// Proofreader flag `nightSource.openInSafari`.
    public var nightSourceOpenInSafariAction: String { pick("Otvori u Safariju", "Open in Safari") }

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
