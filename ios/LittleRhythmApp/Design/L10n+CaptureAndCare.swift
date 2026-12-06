import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - Dnevna nega, Tummy Time & Brain Micro-Insights

    public var careSectionTitle: String { pick("Dnevna nega", "Daily care notes") }
    public var carePrivacyBadge: String {
        pick(
            "Sačuvano samo na ovom telefonu · Lična evidencija",
            "Stored only on this phone · Private record"
        )
    }
    public var careDisclaimer: String {
        pick(
            "Tvoja lična beleška — aplikacija ne daje doze niti rasporede.",
            "Your personal note — this app does not provide doses or schedules."
        )
    }
    public var careVerbGiving: String { pick("Zabeleži davanje", "Log given") }
    public var careVerbApplying: String { pick("Zabeleži nanošenje", "Log applied") }
    public var careOptionalAddPrompt: String {
        pick("Dnevna nega · Opciono · Dodaj stavku", "Daily care notes · Optional · Add item")
    }
    public var careAddItemAction: String { pick("Dodaj stavku", "Add item") }
    public var careManageItems: String { pick("Upravljaj", "Manage") }
    public var careLastEntryPrefix: String { pick("Poslednji unos:", "Last entry:") }
    public var careNoEntriesYet: String { pick("Još nema unosa", "No entries yet") }
    public var careDuplicateConfirmTitle: String {
        pick("Već zabeleženo nedavno", "Already recorded recently")
    }
    public var careDuplicateConfirmBody: String {
        pick(
            "Ova beleška je već sačuvana nedavno. Provera postoji samo da spreči slučajni dupli dodir — želiš li da dodaš još jedan unos?",
            "This note was already saved recently. This check only prevents accidental double-taps — would you like to add another entry?"
        )
    }
    public var careDuplicateConfirmAction: String { pick("Dodaj još jedan unos", "Add another entry") }
    public var careCustomTimeTitle: String { pick("Zabeleži u drugo vreme", "Log at another time") }
    public var careCaregiverOptionalTitle: String { pick("Ko beleži (opciono)", "Logged by (optional)") }

    public var tummyTimeOptionalLabel: String { pick("Opciona nega i pokret", "Optional care & movement") }
    public var tummyTimeQuickAdd: String { "+3 min" }
    public var tummyTimeTodayPrefix: String { pick("Zabeleženo danas:", "Recorded today:") }
    public var tummyTimeCustomTitle: String { pick("Vreme na stomaku", "Tummy time") }
    public var tummyTimeMinutesLabel: String { pick("Trajanje u minutima", "Duration in minutes") }

    public var brainInsightSectionTitle: String {
        pick("Šta bebin mozak radi sada", "What baby's brain is doing now")
    }
    public var brainInsightNextAction: String { pick("Sledeća", "Next") }
    public var brainInsightReadMoreAction: String { pick("Pročitaj u Nauka", "Read in Science") }

    // MARK: - Rhythm & Science Shared Labels

    public var rhythmClockTitle: String { pick("24-časovni sat ritma", "24-hour rhythm clock") }
    public var rhythmShareAction: String { pick("Podeli ritam", "Share rhythm") }
    public var rhythmClockCenterHint: String {
        pick("Dodirni za detalje segmenata dana", "Tap for day segment details")
    }
    public var rhythmClockNoSleepShort: String { pick("Nema sna", "No sleep") }
    public var rhythmClockSleepUnit: String { pick("sna", "sleep") }
    public var rhythmClockNoRecordsShort: String { pick("Nema zapisa", "No records") }
    public var rhythmSegmentsEmpty: String {
        pick("Nema zabeleženih segmenata za ovaj dan.", "No recorded segments for this day.")
    }
    public var rhythmSegmentsDayTag: String { pick("Dan", "Day") }
    public var rhythmSegmentsNightTag: String { pick("Noć", "Night") }
    public var rhythmEmptyTitle: String { pick("Još nema zabeleženog ritma", "No recorded rhythm yet") }
    public var rhythmEmptyBody: String {
        pick(
            "Kada zabeležiš san ili hranjenje, ovde će se prikazati lukovi dana.",
            "Once you log sleep or feeds, daily arcs will appear here."
        )
    }
    public var rhythmDisclaimer: String {
        pick(
            "Prikaz sadrži samo zabeležene unose. Dani bez zapisa ne znače da se događaj nije desio.",
            "This view shows recorded entries only. Days without entries do not mean nothing occurred."
        )
    }
    public var scienceEmptyArticles: String {
        locale.localizedCopy(
            "nauka.empty.articles", fallback: pick("Trenutno nema tekstova.", "There are no articles right now.")
        )
    }
    public var scienceHeaderTitle: String { pick("Nauka koja donosi mir", "Science that brings calm") }
    public var scienceDecoderTitle: String { pick("Da li je ovo normalno?", "Is this normal?") }
    public var scienceDecoderAttribution: String {
        pick(
            "Dr Mark Blumberg, University of Iowa · Česta ponašanja u ranom snu",
            "Dr. Mark Blumberg, University of Iowa · Common early sleep behaviors"
        )
    }
    public var scienceDecoderWhenToCheckTitle: String {
        pick("Kada proveriti sa pedijatrom", "When to check with a pediatrician")
    }
    public var scienceDisclaimer: String {
        pick(
            "Opšte naučne informacije o ranom razvoju — nisu zamena za savet pedijatra.",
            "General developmental science — not a substitute for pediatric advice."
        )
    }
    public var scienceArticlesSectionTitle: String {
        pick("Istraživanja o ranom razvoju", "Early development research")
    }
    public var scienceCitationSourceLabel: String { pick("Izvor", "Source") }
    public var scienceOfficialReferencesTitle: String { pick("Zvanični izvori", "Official references") }
    public var scienceTakeawayTitle: String { pick("Ukratko", "Key takeaway") }
    public var scienceArticleOpenHint: String {
        pick("Dodirni da otvoriš članak", "Tap to open article")
    }
    public func scienceAgeTag(for articleId: ScienceArticleID) -> String {
        ScienceArticleAgeTag.label(for: articleId, locale: locale)
    }
    public func scienceReadingMinutes(_ minutes: Int) -> String {
        pick("~\(minutes) min čitanja", "~\(minutes) min read")
    }

    // MARK: - Universal 1-Tap Undo

    public var undoCreatedBannerText: String { pick("Sačuvano", "Saved") }
    public var undoFeedCreatedBannerText: String { pick("Hranjenje je sačuvano", "Feed saved") }
    public var editSavedConfirmation: String { pick("Izmena je sačuvana", "Changes saved") }
    public var careItemSavedConfirmation: String { pick("Stavka je sačuvana", "Item saved") }
    public var undoCreatedAction: String { pick("Poništi", "Undo") }
    public var undoDeletedBannerText: String { pick("Zapis je obrisan", "Entry deleted") }
    public var careDeletedBannerText: String { pick("Unos nege je obrisan", "Care entry deleted") }
    public var undoDeletedAction: String { pick("Vrati", "Undo") }
    public var undoTimerDiscardedBannerText: String { pick("Tajmer je odbačen", "Timer discarded") }
    public var undoCreatedVoiceOverAnnouncement: String { pick("Unos je poništen", "Entry undone") }
    public var undoDeletedVoiceOverAnnouncement: String { pick("Zapis je vraćen", "Entry restored") }
    public var undoTimerRestoredVoiceOverAnnouncement: String { pick("Tajmer je vraćen", "Timer restored") }
    public var sleepAdjustStartTimeFullAction: String { pick("Ispravi vreme početka", "Adjust start time") }
    public var sleepWhereLabel: String { pick("Gde spava", "Where sleeping") }
    public var liveTimerSincePrefix: String { pick("od", "since") }
    public var liveTimerTotalPrefix: String { pick("ukupno", "total") }
    public var liveTimerMoreOptionsLabel: String { pick("Više opcija", "More options") }
    public var liveTimerNursingTitle: String { pick("Dojenje", "Nursing") }
    public var undoBannerText: String { undoDeletedBannerText }
    public var undoAction: String { undoDeletedAction }

    public func undoBannerTitle(for state: UndoBannerState) -> String {
        switch state {
        case .created(let event):
            return event.kind == .feed ? undoFeedCreatedBannerText : undoCreatedBannerText
        case .careCreated:
            return undoCreatedBannerText
        case .deleted:
            return undoDeletedBannerText
        case .careDeleted:
            return careDeletedBannerText
        case .sleepTimerDiscarded, .feedTimerDiscarded:
            return undoTimerDiscardedBannerText
        }
    }

    public func undoBannerActionTitle(for state: UndoBannerState) -> String {
        switch state {
        case .created, .careCreated:
            return undoCreatedAction
        case .deleted, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded:
            return undoDeletedAction
        }
    }

    // MARK: - Capture & Edit

    public var recordNowAction: String { pick("Zabeleži sada", "Record now") }
    public var doneAction: String { pick("Gotovo", "Done") }
    public var feedLogWithoutTimerAction: String { pick("Zabeleži bez tajmera", "Log without timer") }
    public var feedMoreDetailsAction: String {
        pick("Više detalja (količina, vreme, beleška)", "More details (volume, time, note)")
    }
    public var feedTimerStartsNowHelper: String {
        pick(
            "Pokreće tajmer uživo od sada. Za raniji unos otvori „Više detalja“ ispod.",
            "Starts a live timer from now. To log an earlier feed, open \"More details\" below."
        )
    }
    public var homeOptionalCareToggleTitle: String {
        pick("Dnevna nega i vreme na stomaku", "Daily care & tummy time")
    }
    public var enterEarlierTimeAction: String { pick("Unesi ranije vreme", "Enter earlier time") }
    public var timeSectionTitle: String { pick("Vreme", "Time") }
    public var offsetNow: String { pick("Sada", "Now") }
    public var offset5m: String { pick("Pre 5 min", "5m ago") }
    public var offset10m: String { pick("Pre 10 min", "10m ago") }
    public var offset15m: String { pick("Pre 15 min", "15m ago") }
    public var offset30m: String { pick("Pre 30 min", "30m ago") }
    public var offsetCustom: String { pick("Drugo vreme…", "Other time…") }
    public var optionalDetailsNote: String {
        pick("Svi detalji ispod su opcioni.", "All details below are optional.")
    }

    public var feedModeQuick: String { pick("Brzi unos", "Quick log") }
    public var feedModeTimer: String { pick("Tajmer dojenja", "Nursing timer") }
    public var feedMethodTitle: String { pick("Način (opciono)", "Method (optional)") }
    public var feedMethodBreast: String { pick("Dojenje", "Breast") }
    public var feedMethodBottle: String { pick("Flašica", "Bottle") }
    public var feedBottleContentTitle: String { pick("Sadržaj flašice (opciono)", "Bottle contents (optional)") }
    public var feedBottleBreastMilk: String { pick("Izdojeno mleko", "Expressed milk") }
    public var feedBottleFormula: String { pick("Adaptirana formula", "Formula") }
    public var feedSideTitle: String { pick("Strana (opciono)", "Side (optional)") }
    public var sideLeft: String { pick("Leva", "Left") }
    public var sideRight: String { pick("Desna", "Right") }
    public var sideBoth: String { pick("Obe", "Both") }
    public var feedManualDurationsTitle: String {
        pick("Trajanje po strani (opciono)", "Duration per side (optional)")
    }
    public var feedVolumeTitle: String { pick("Količina u ml (opciono)", "Volume in ml (optional)") }
    public var feedVolumeUnspecified: String { pick("Bez unosa ml", "No ml") }

    public func feedVolumeUnitTitle(unit: VolumeUnit) -> String {
        switch unit {
        case .ml:
            return feedVolumeTitle
        case .oz:
            return pick("Količina u oz (opciono)", "Volume in oz (optional)")
        }
    }

    public func feedVolumeUnspecified(unit: VolumeUnit) -> String {
        switch unit {
        case .ml:
            return feedVolumeUnspecified
        case .oz:
            return pick("Bez unosa oz", "No oz")
        }
    }

    public var noteOptionalTitle: String {
        pick("Beleška (opciono, do 160 znakova)", "Note (optional, up to 160 chars)")
    }
    public var notePlaceholder: String { pick("Kratka beleška...", "Short note...") }

    public var diaperTypeTitle: String { pick("Stanje pelene (opciono)", "Diaper state (optional)") }
    public var diaperWet: String { pick("Mokra", "Wet") }
    public var diaperDirty: String { pick("Prljava", "Dirty") }
    public var diaperBoth: String { pick("Oboje", "Both") }
    public var diaperUnspecifiedSave: String {
        pick("Zabeleži sada (bez detalja)", "Record now (no details)")
    }
    public var stoolNoteTitle: String {
        pick("Izgled stolice (opciono, za Prljava ili Oboje)", "Stool appearance (optional, for Dirty or Both)")
    }
    public var diaperStoolNoteAutoTypeHelper: String {
        pick(
            "Izgled stolice čuva se uz „Prljava“ ili „Oboje“.",
            "Stool appearance is saved with \"Dirty\" or \"Both\"."
        )
    }

    public var sleepModeTimer: String { pick("Pokreni tajmer", "Start timer") }
    public var sleepModeCompleted: String { pick("Unesi vreme spavanja", "Enter sleep time") }
    public var sleepStartLabel: String { pick("Početak", "Start") }
    public var sleepEndLabel: String { pick("Kraj", "End") }
    public func sleepComputedDurationHelper(_ formatted: String) -> String {
        pick("Trajanje: \(formatted)", "Duration: \(formatted)")
    }
    public var sleepInvalidRangeHelper: String {
        pick(
            "Kraj spavanja treba da bude posle početka.",
            "End time needs to be after the start time."
        )
    }
    public var sleepEditActiveTitle: String { pick("Uredi aktivno spavanje", "Edit active sleep") }
    public var sleepStartButton: String { pick("Pokreni tajmer", "Start timer") }
    public var sleepSaveCompletedButton: String { pick("Sačuvaj spavanje", "Save sleep") }
    public var sleepUpdateStartButton: String { pick("Sačuvaj početak", "Save start time") }
    public var sleepTagsTitle: String { pick("Okolnosti spavanja (opciono)", "Sleep context (optional)") }
    public var sleepTagCrib: String { pick("Krevetac", "Crib") }
    public var sleepTagContact: String { pick("Naručje", "Contact") }
    public var sleepTagStroller: String { pick("Kolica", "Stroller") }
    public var sleepTagActive: String { pick("Aktivan san", "Active sleep") }
    public var editTitle: String { pick("Izmeni zapis", "Edit entry") }

    public func sleepTagTitle(_ tag: SleepTag) -> String {
        switch tag {
        case .crib: return sleepTagCrib
        case .contact: return sleepTagContact
        case .stroller: return sleepTagStroller
        case .activeTwitchy: return sleepTagActive
        }
    }

    public func careActionButtonTitle(_ verb: CareActionVerb) -> String {
        switch verb {
        case .giving: return careVerbGiving
        case .applying: return careVerbApplying
        }
    }

    public func sideName(_ side: BreastSide) -> String {
        switch side {
        case .left: return pick("leva", "left")
        case .right: return pick("desna", "right")
        case .both: return pick("obe", "both")
        }
    }

    // MARK: - 3 a.m. Forgiveness (CRAFT-007)

    public var cancelResumeKeepSavedAction: String {
        pick("Otkaži nastavak (zadrži zapis)", "Cancel resume (keep saved log)")
    }

    public func resumedTimerIncludeGapLabel(minutes: Int) -> String {
        pick("Uračunaj pauzu (\(minutes) min)", "Include \(minutes)m gap")
    }

    public func resumedTimerSkipGapLabel(minutes: Int) -> String {
        pick("Bez pauze (\(minutes) min)", "Skip \(minutes)m gap")
    }

    var feedQuickNursing: String {
        locale.localizedCopy("feed.quick.nursing", fallback: pick("Podoj", "Nursing"))
    }

    func feedQuickBottleAmount(_ amount: String) -> String {
        let format = locale.localizedCopy("feed.quick.bottleAmount", fallback: pick("Flašica · %@", "Bottle · %@"))
        return String(format: format, amount)
    }

    public func feedQuickLogOppositeSide(_ side: BreastSide) -> String {
        switch side {
        case .left: return pick("Zabeleži podoj · Leva", "Log nursing · Left")
        case .right: return pick("Zabeleži podoj · Desna", "Log nursing · Right")
        case .both: return pick("Zabeleži podoj · Obe", "Log nursing · Both")
        }
    }

    public func feedLastSideBadge(_ side: BreastSide) -> String? {
        switch side {
        case .left: return pick("Poslednja: Leva", "Last: Left")
        case .right: return pick("Poslednja: Desna", "Last: Right")
        case .both: return nil
        }
    }

    public func homeStartNursingTimerMenuAction(side: BreastSide) -> String {
        switch side {
        case .left: return pick("Pokreni tajmer dojenja · Leva", "Start nursing timer · Left")
        case .right: return pick("Pokreni tajmer dojenja · Desna", "Start nursing timer · Right")
        case .both: return pick("Pokreni tajmer dojenja", "Start nursing timer")
        }
    }

    public var homeStartSleepTimerMenuAction: String {
        pick("Pokreni tajmer spavanja", "Start sleep timer")
    }

    public func feedAnchorQualifier(_ anchor: FeedTimestampAnchor) -> String {
        switch anchor {
        case .start: return pick("od početka", "from start")
        case .end: return pick("od kraja", "from end")
        }
    }
}
