import Foundation
import LittleRhythmCore

/// Deterministic localization mapping aligned 1:1 with `Localizable.xcstrings`
/// and `COPY_GLOSSARY_SR.md`. Supports instant in-app switching between `sr-Latn` and `en`.
public struct L10n: Sendable {
    public let locale: AppLocale

    public init(locale: AppLocale) {
        self.locale = locale
    }

    func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    // MARK: - Brand, Tabs & Screens

    public var appName: String { pick("Mali Ritam", "Little Rhythm") }
    public var themeDayName: String { pick("Jutarnji lan", "Morning Linen") }
    public var themeNightName: String { pick("Noćni mir", "Night Calm") }
    public var tabHome: String { pick("Početna", "Home") }
    public var tabRhythm: String { pick("Ritam", "Rhythm") }
    public var tabScience: String { pick("Nauka", "Science") }
    public var tabHistory: String { pick("Zapisi", "Log") }
    public var screenHandoffTitle: String { pick("Za smenu", "Shift Handoff") }
    public var screenCheckupTitle: String { pick("Za pregled", "For Checkup") }
    public var screenPostcardTitle: String { pick("Dnevna razglednica", "Daily Postcard") }
    public var screenSettingsTitle: String { pick("Podešavanja", "Settings") }
    public var moreMenuTitle: String { pick("Pregledi", "Views") }

    // MARK: - Onboarding

    public var onboardingCta: String { pick("Počni bez naloga", "Start without an account") }
    public var onboardingSubtitle: String {
        pick("Zapiši samo ono što želiš da zapamtiš.", "Record only what you want to remember.")
    }
    public var onboardingPrivacyDisclosureTitle: String {
        pick("Kako se čuvaju podaci?", "How are records stored?")
    }
    public var onboardingBulletLocalTitle: String {
        pick("Sve ostaje samo na ovom telefonu", "Everything stays on this phone")
    }
    public var onboardingBulletLocalBody: String {
        locale.localizedCopy(
            "onboarding.bullet.local.body",
            fallback: pick(
                """
                Podaci se čuvaju lokalno na ovom iPhone-u i u tvojoj šifrovanoj rezervnoj kopiji \
                uređaja, bez naloga i bez praćenja.
                """,
                """
                Records stay stored locally on this iPhone and in your own encrypted device backup, \
                with no account and no analytics.
                """
            )
        )
    }
    public var onboardingBulletSparseTitle: String {
        pick("Bez pritiska i bez procena", "No pressure and no scoring")
    }
    public var onboardingBulletSparseBody: String {
        pick(
            "Beležiš samo kada ti pomaže. Pauze su u redu, a po potrebi možeš da izvezeš CSV ili JSON kopiju.",
            "Log only when it helps. Gaps are fine, and you can export a CSV or JSON copy whenever you choose."
        )
    }
    public var onboardingThemePreviewLabel: String {
        pick("Izgled za dan i noć", "Day & night look")
    }
    public var onboardingWelcomeSubtitle: String {
        pick(
            "Mirna noćna beležnica za prve mesece. Zapiši samo ono što želiš da zapamtiš.",
            "A calm bedside notebook for the early months. Record only what you want to remember."
        )
    }

    public func onboardingCircadianWelcome(period: CircadianPeriod, localTime: String) -> String {
        switch period {
        case .lateNight:
            return pick(
                "Tišina u \(localTime). Ne moraš ništa da držiš u glavi — samo ostavi ovaj trenutak ovde.",
                "Awake at \(localTime). You don't need to hold it all in your head — just leave this moment here."
            )
        case .morning:
            return pick(
                "Dobro jutro. Tvoja mirna sveska za prve mesece.",
                "Good morning. A calm notebook for the first months."
            )
        case .day:
            return pick(
                "Mirna sveska za prve mesece. Bez naloga, bez pritiska.",
                "A calm notebook for the first months. No account, no pressure."
            )
        case .evening:
            return pick(
                "Mirno veče. Zapiši samo ono što želiš da zapamtiš.",
                "Quiet evening. Record only what you want to remember."
            )
        }
    }
    public var onboardingContinueAction: String { pick("Nastavi", "Continue") }
    public var onboardingBackAction: String { pick("Nazad", "Back") }
    public var onboardingPrivacyTitle: String { pick("Sve ostaje na tvom telefonu", "Everything stays on your phone") }
    public var onboardingPrivacyNoAccountTitle: String {
        pick("Bez naloga i bez praćenja", "No account and no tracking")
    }
    public var onboardingProfileTitle: String { pick("Ako želiš, dodaj nadimak", "Add a nickname, if you'd like") }
    public var onboardingProfileSubtitle: String {
        pick(
            "Sve je potpuno opciono i možeš da promeniš kasnije u Podešavanjima.",
            "Everything is completely optional and can be changed anytime in Settings."
        )
    }
    public var onboardingBirthDateLabel: String { pick("Datum rođenja", "Birth date") }
    public var onboardingImportCSVTitle: String {
        pick("Prenesi zapise iz Nara / Huckleberry CSV", "Import logs from Nara / Huckleberry CSV")
    }
    public var onboardingImportCSVSubtitle: String {
        pick("Opciono · Uvezi postojeće zapise lokalno", "Optional · Import existing logs locally")
    }
    public func onboardingImportedCSVCount(_ count: Int) -> String {
        pick("Uvezeno unosa: \(count)", "Imported entries: \(count)")
    }
    public var onboardingCSVSheetTitle: String { pick("Uvoz iz CSV datoteke", "Import from CSV file") }
    public var onboardingCSVSheetDescription: String {
        pick(
            "Automatski prepoznaje Nara Baby ili Huckleberry CSV datoteke i uvozi spavanje, hranjenje i pelene sa zaštitom od duplikata.",
            "Automatically detects Nara Baby or Huckleberry CSV exports and imports sleep, feeds, and diapers with duplicate protection."
        )
    }
    public var onboardingCSVChooseFileAction: String { pick("Izaberi CSV datoteku", "Choose CSV file") }
    public var onboardingCSVConfirmAction: String { pick("Potvrdi CSV uvoz", "Confirm CSV import") }
    public func onboardingCSVDetectedSource(_ source: String) -> String {
        pick("Prepoznat izvor: \(source)", "Detected source: \(source)")
    }
    public func onboardingCSVPreviewSummary(mapped: Int, skipped: Int, duplicates: Int, invalid: Int) -> String {
        pick(
            "Pronađeni unosi: \(mapped) · Preskočeno: \(skipped) · Duplikati: \(duplicates) · Neispravni: \(invalid)",
            "Mapped entries: \(mapped) · Skipped: \(skipped) · Duplicates: \(duplicates) · Invalid: \(invalid)"
        )
    }
    public var onboardingCSVReadError: String {
        pick(
            "Izabrana datoteka nije mogla da se učita. Proveri da li je preuzeta sa iCloud Drive-a.",
            "Couldn't read the selected file. Check that the file is downloaded from iCloud Drive."
        )
    }
    public var postcardRenderError: String {
        pick(
            "Slika nije mogla da se pripremi. Pokušaj ponovo ili izaberi Tekst format.",
            "Couldn't prepare the image. Try again or switch to the Text format."
        )
    }
    public var csvImportingStatus: String { pick("Učitavam CSV…", "Importing CSV…") }
    public var csvPreparingExportStatus: String { pick("Pripremam CSV…", "Preparing CSV…") }
    public var storageRetryingLabel: String { pick("Povezujem se…", "Connecting…") }

    // MARK: - Home & Active Timers

    public var homeDanasTitle: String { pick("Danas", "Today") }
    public var homeDanasLastFeedPrefix: String { pick("Poslednje hranjenje", "Last feed") }
    public var homeDanasBottleLabel: String { pick("Flašica", "Bottle") }
    public var homeDanasSleepActive: String { pick("U toku", "In progress") }
    public var homeDanasTodaySuffix: String { pick("danas", "today") }
    public var homeDanasEmptyHint: String { pick("Još nema unosa za danas.", "No entries logged yet today.") }
    public var homeFeedPadHintDismiss: String { pick("Sakrij savet", "Dismiss hint") }
    public var homeEmptyLedgerTitle: String { pick("Još nema zabeleženih unosa.", "No entries recorded yet.") }
    public var homeEmptyLedgerHint: String {
        pick(
            "Dodirni dugme ispod kada poželiš da zabeležiš prvi unos.",
            "Tap a button below whenever you want to log your first entry."
        )
    }

    public func homeDanasSideDetail(_ side: BreastSide) -> String {
        switch side {
        case .left: return pick("leva strana", "left side")
        case .right: return pick("desna strana", "right side")
        case .both: return pick("obe strane", "both sides")
        }
    }

    public func homeDanasDiaperTypeLabel(_ type: DiaperType) -> String {
        switch type {
        case .wet: return diaperWet
        case .dirty: return diaperDirty
        case .both: return diaperBoth
        }
    }

    public func homeDanasRelativeTime(seconds: TimeInterval) -> String {
        let totalMinutes = Int((max(0, seconds) / 60.0).rounded(.down))
        if totalMinutes < 1 { return pick("upravo sada", "just now") }
        if totalMinutes < 60 { return pick("pre \(totalMinutes) min", "\(totalMinutes) min ago") }
        if totalMinutes < 48 * 60 {
            let hours = totalMinutes / 60
            let minutes = totalMinutes % 60
            if minutes == 0 { return pick("pre \(hours) h", "\(hours) h ago") }
            return pick("pre \(hours) h \(minutes) min", "\(hours) h \(minutes) min ago")
        }
        let days = totalMinutes / (24 * 60)
        return locale == .srLatn
            ? "pre \(SerbianFormatter.formatPlural(count: days, one: "dan", few: "dana", many: "dana"))"
            : (days == 1 ? "1 day ago" : "\(days) days ago")
    }

    public func homeDanasCompactDuration(seconds: TimeInterval) -> String {
        let clamped = max(0, seconds)
        if clamped < 60 { return "< 1 min" }
        let totalMinutes = Int((clamped / 60.0).rounded())
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    public var homeLedgerTitle: String { pick("Poslednji zapisi", "Latest records") }
    public var homeLastFeedPrefix: String { pick("Poslednje zabeleženo hranjenje", "Last recorded feed") }
    public var homeLastDiaperPrefix: String { pick("Poslednja zabeležena pelena", "Last recorded diaper") }
    public var homeLastSleepPrefix: String { pick("Poslednje zabeleženo spavanje", "Last recorded sleep") }
    public var homeEmptyFeed: String { pick("Još nema zapisa za hranjenje.", "No feed records yet.") }
    public var homeEmptyDiaper: String { pick("Još nema zapisa za pelenu.", "No diaper records yet.") }
    public var homeEmptySleep: String { pick("Još nema zapisa za spavanje.", "No sleep records yet.") }
    public var feedLastSideMemory: String { pick("Poslednje zabeleženo:", "Last recorded:") }
    public var actionFeed: String { pick("Hranjenje", "Feed") }
    public var actionDiaper: String { pick("Pelena", "Diaper") }
    public var actionSleep: String { pick("Spavanje", "Sleep") }
    public var tummyTimeTitle: String { pick("Vreme na stomaku", "Tummy time") }

    public var sleepInProgressTitle: String { pick("Spavanje je u toku", "Sleep in progress") }
    public var sleepStartedAtPrefix: String { pick("Počelo u", "Started at") }
    public var sleepStopAction: String { pick("Zaustavi tajmer", "Stop timer") }
    public var sleepAdjustStartAction: String { pick("Ispravi vreme", "Adjust time") }
    public var sleepDiscardTimerAction: String { pick("Odbaci tajmer", "Discard timer") }
    public var sleepLongRunningNotice: String {
        pick(
            "Tajmer je još uključen. Možeš da ispraviš vreme ili odbaciš tajmer.",
            "Timer is still running. You can adjust the time or discard the timer."
        )
    }
    public var sleepClockRollbackNotice: String {
        pick(
            "Vreme na uređaju se promenilo od pokretanja tajmera. Proveri ili ispravi početak spavanja.",
            "Device time changed since the timer started. Review or adjust the sleep start time."
        )
    }

    public var feedInProgressTitle: String { pick("Dojenje u toku", "Nursing in progress") }
    public var feedLeftSideButton: String { pick("Leva strana", "Left side") }
    public var feedRightSideButton: String { pick("Desna strana", "Right side") }
    public var feedPauseAction: String { pick("Pauziraj", "Pause") }
    public var feedResumeAction: String { pick("Nastavi", "Resume") }
    public var feedPausedBadge: String { pick("Pauzirano", "Paused") }
    public var feedSaveNursingAction: String { pick("Sačuvaj podoj", "Save nursing") }
    public var feedDiscardTimerAction: String { pick("Odbaci tajmer", "Discard timer") }
    public var feedTotalLabel: String { pick("Ukupno", "Total") }
    public var feedSwitchToSidePrefix: String { pick("Prebaci na:", "Switch to:") }
    public var feedLongRunningNotice: String {
        pick(
            "Tajmer dojenja je još uključen. Proveri ili sačuvaj kada ti odgovara.",
            "Nursing timer is still running. Review or save whenever ready."
        )
    }
    public var feedClockRollbackNotice: String {
        pick(
            "Vreme na uređaju se promenilo od pokretanja tajmera dojenja.",
            "Device time changed since the nursing timer started."
        )
    }

    public var momNoteHeader: String { pick("Mala poruka za tebe", "A quiet note for you") }
    public var dismissAction: String { pick("Sakrij", "Dismiss") }
    public var closeAction: String { pick("Zatvori", "Close") }
    public var goToHomeAction: String { pick("Otvori Početnu", "Go to Home") }
    public var openDeviceSettingsAction: String { pick("Otvori Podešavanja iPhone-a", "Open iPhone Settings") }
    public var saveAction: String { pick("Sačuvaj", "Save") }
    public var cancelAction: String { pick("Otkaži", "Cancel") }
    public var editAction: String { pick("Izmeni", "Edit") }
    public var deleteAction: String { pick("Obriši", "Delete") }
}
