import Foundation
import LittleRhythmCore
import Observation
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

#if canImport(WidgetKit) && os(iOS)
import WidgetKit
#endif

/// Top-level 4-tab destinations in `RootView`.
public enum MainTab: Hashable, Sendable {
    case home
    case rhythm
    case science
    case history
}

public typealias RootTab = MainTab

/// Category filters on Tab 4 (`Zapisi`).
public enum HistoryFilter: Hashable, Sendable {
    case all
    case sleep
    case feed
    case diaper
    case tummyTime
    case care
}

/// Typed state for the 8-second universal 1-tap Undo banner.
public enum UndoBannerState: Equatable, Sendable {
    case created(BabyEvent)
    case deleted(BabyEvent)
    case careCreated(CareEntry)
    case careDeleted(CareEntry)
    case sleepTimerDiscarded(ActiveSleepDraft)
    case feedTimerDiscarded(ActiveFeedDraft)
    case sleepTimerStarted(ActiveSleepDraft)
    case feedTimerStarted(ActiveFeedDraft)
    /// A saved correction, named by the entry or timer it changed. No buttons (bedside spec §5).
    case editSaved(UUID)

    public var id: UUID {
        switch self {
        case .created(let event), .deleted(let event):
            return event.id
        case .careCreated(let entry), .careDeleted(let entry):
            return entry.id
        case .sleepTimerDiscarded(let draft), .sleepTimerStarted(let draft):
            return draft.id
        case .feedTimerDiscarded(let draft), .feedTimerStarted(let draft):
            return draft.id
        case .editSaved(let id):
            return id
        }
    }

    public var event: BabyEvent? {
        switch self {
        case .created(let event), .deleted(let event):
            return event
        case .careCreated, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded, .sleepTimerStarted,
            .feedTimerStarted, .editSaved:
            return nil
        }
    }

    public var careEntry: CareEntry? {
        switch self {
        case .careCreated(let entry), .careDeleted(let entry):
            return entry
        case .created, .deleted, .sleepTimerDiscarded, .feedTimerDiscarded, .sleepTimerStarted,
            .feedTimerStarted, .editSaved:
            return nil
        }
    }
}

/// Main-actor state coordinator bridging SwiftUI views to `LittleRhythmCore`.
@MainActor
@Observable
public final class AppStore {
    var service: EventService
    var careService: CareTherapyService?
    var repository: (any EventRepository & CareRepository)?
    let clock: any Clock
    let haptics: NurseryHaptics
    private let liveActivity: SleepLiveActivityController
    private let feedLiveActivity: FeedLiveActivityController

    public var selectedTab: RootTab = .home
    public var focusedScienceArticleId: ScienceArticleID? = nil
    public var pendingOpenWeeklyCompare: Bool = false

    public private(set) var preferences: UserPreferences
    public private(set) var babyProfile: BabyProfile
    public private(set) var developmentalStage: DevelopmentalStage?
    public private(set) var currentSchemaVersion: Int? = nil
    public private(set) var storageConnectionState: StorageConnectionState
    public private(set) var home: HomeSnapshot
    public private(set) var history: [BabyEvent]
    public private(set) var activeLoggedDaysCount: Int = 0
    public private(set) var rhythmDays: [RhythmDaySummary]
    public private(set) var contextualInsights: [BrainMicroInsight]
    public private(set) var careItems: [CareItem]
    public private(set) var careEntries: [CareEntry]
    public private(set) var latestCareEntryByItemId: [UUID: CareEntry]
    public private(set) var handoff: ShiftHandoffSnapshot
    public private(set) var checkup24h: CheckupSnapshot
    public private(set) var checkup3d: CheckupSnapshot

    public var historyFilter: HistoryFilter = .all
    public private(set) var isSubmitting: Bool = false
    public private(set) var undoBanner: UndoBannerState? = nil
    public private(set) var undoToastState: UndoToastState? = nil
    public var undoBannerEvent: BabyEvent? { undoBanner?.event }
    public private(set) var currentMomNote: MomSupportNote? = nil
    public var lastErrorMessage: String? = nil
    public var isPrivacyShieldActive: Bool = false
    public private(set) var isBootstrapped: Bool = false
    public private(set) var pendingFirstLogSettle: Bool = false
    public var pendingPostcardDay: RhythmDaySummary? = nil
    public var pendingPostcardFormat: RitamExportFormat = .postcard

    public var isStorageUnavailable: Bool { storageConnectionState.isUnavailable }
    public var canPersistUserWrites: Bool { storageConnectionState.allowsUserWrites }

    var pendingPersistentDatabaseURL: URL? = nil
    var protectedDataUnlockTask: Task<Void, Never>? = nil

    @ObservationIgnored var zajednoRuntime: ZajednoAppRuntime? = nil
    @ObservationIgnored var isReloadingFromZajednoRemote = false

    #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
    @ObservationIgnored var firstLoadSimulation = FirstLoadSimulation.requested
    #endif

    /// What the newest bottle did to the usual amount, for its own Undo only (`AppStore+Feedback`).
    @ObservationIgnored var usualBottleChange: UsualBottleChange?
    private var momNoteIndex: Int = 0
    private var undoDismissTask: Task<Void, Never>?
    private var announcementTask: Task<Void, Never>?

    public init(
        service: EventService,
        careService: CareTherapyService? = nil,
        repository: (any EventRepository & CareRepository)? = nil,
        clock: any Clock = SystemClock(),
        haptics: NurseryHaptics? = nil,
        liveActivity: SleepLiveActivityController? = nil,
        feedLiveActivity: FeedLiveActivityController? = nil,
        storageConnectionState: StorageConnectionState = .persistent
    ) {
        self.service = service
        self.careService = careService
        self.repository = repository
        self.clock = clock
        self.haptics = haptics ?? NurseryHaptics()
        self.liveActivity = liveActivity ?? SleepLiveActivityController()
        self.feedLiveActivity = feedLiveActivity ?? FeedLiveActivityController()
        self.storageConnectionState = storageConnectionState

        let now = clock.now
        self.preferences = UserPreferences()
        self.babyProfile = BabyProfile(createdAtUtc: now, updatedAtUtc: now)
        self.developmentalStage = nil
        self.home = HomeSnapshot(
            lastFeed: nil,
            lastDiaper: nil,
            lastCompletedSleep: nil,
            activeSleep: nil,
            activeFeed: nil,
            lastBreastSideMemory: nil,
            lastTummyTime: nil,
            todayTummyTimeMinutes: nil,
            generatedAtUtc: now
        )
        self.history = []
        self.rhythmDays = RhythmEngine.computeSevenDayRhythm(
            events: [],
            activeSleep: nil,
            now: now,
            timeZone: clock.timeZone
        )
        self.contextualInsights = ScienceCatalog.selectContextualInsights(
            events: [],
            activeSleep: nil,
            activeFeed: nil,
            now: now,
            timeZone: clock.timeZone
        )
        self.careItems = []
        self.careEntries = []
        self.latestCareEntryByItemId = [:]
        self.handoff = ShiftHandoffSnapshot(
            lastFeed: nil,
            lastDiaper: nil,
            lastCompletedSleep: nil,
            isLocalSleepTimerRunning: false,
            isLocalFeedTimerRunning: false,
            recentLast24h: [],
            generatedAtUtc: now
        )
        self.checkup24h = CheckupSnapshot(range: .last24Hours, groups: [], totalRecordedCount: 0)
        self.checkup3d = CheckupSnapshot(range: .lastThreeLocalDates, groups: [], totalRecordedCount: 0)
    }

    public static func makePersistentStore() -> AppStore {
        buildPersistentOrDeferredStore()
    }

    // MARK: - Computed Helpers

    public var currentNow: Date { clock.now }
    public var currentTimeZone: TimeZone { clock.timeZone }
    public func currentMonotonicSample() -> MonotonicSample? { clock.monotonicSample() }
    public var l10n: L10n { L10n(locale: preferences.preferredLocale) }

    public var pinnedCareItems: [CareItem] {
        careItems.filter { $0.isPinned && !$0.isArchived }
    }

    public var activeCareItems: [CareItem] {
        careItems.filter { !$0.isArchived }
    }

    public var archivedCareItems: [CareItem] {
        careItems.filter(\.isArchived)
    }

    public var filteredEventsForHistory: [BabyEvent] {
        switch historyFilter {
        case .all:
            return history
        case .sleep:
            return history.filter { $0.kind == .sleep }
        case .feed:
            return history.filter { $0.kind == .feed }
        case .diaper:
            return history.filter { $0.kind == .diaper }
        case .tummyTime:
            return history.filter { $0.kind == .tummyTime }
        case .care:
            return []
        }
    }

    public var filteredHistory: [BabyEvent] {
        filteredEventsForHistory
    }

    public var caregiverPollURL: URL? {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: "LittleRhythmCaregiverPollURL") as? String else {
            return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
            !trimmed.contains("$("),
            let url = URL(string: trimmed),
            url.scheme?.lowercased() == "https",
            let host = url.host,
            !host.isEmpty
        else {
            return nil
        }
        return url
    }

    public func resolvedTheme(systemIsDark: Bool) -> ResolvedTheme {
        ThemeResolver.resolve(
            preference: preferences.themePreference,
            autoNightHoursEnabled: preferences.autoNightHoursEnabled,
            systemIsDark: systemIsDark,
            now: clock.now,
            timeZone: clock.timeZone,
            hasCompletedOnboarding: preferences.hasCompletedOnboarding,
            quickOverride: preferences.quickThemeOverride
        )
    }

    public var paletteForSystemLight: NurseryPalette {
        NurseryPalette.palette(for: resolvedTheme(systemIsDark: false))
    }

    // MARK: - Lifecycle & Refresh

    public func bootstrap() async {
        _ = await reconnectPersistentStoreIfNeeded()
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        let launchArgs = ProcessInfo.processInfo.arguments
        if canPersistUserWrites, launchArgs.contains("-UITestResetLocalData") {
            try? await service.eraseAllData()
        }
        var pendingSeedOutcome: UITestScenarioSeeder.SeedOutcome?
        if canPersistUserWrites,
            let seedFlagIndex = launchArgs.firstIndex(of: "-UITestSeedScenario"),
            seedFlagIndex + 1 < launchArgs.count,
            let repository
        {
            let scenarioId = launchArgs[seedFlagIndex + 1]
            pendingSeedOutcome = try? await UITestScenarioSeeder.seed(
                scenario: scenarioId,
                repository: repository,
                clock: clock
            )
        }
        #endif
        DatabaseLocator.purgeTemporaryExportFiles()
        DatabaseLocator.purgeVisualExportTempFiles()
        if canPersistUserWrites {
            attachZajednoRuntimeIfNeeded()
            await reloadAll()
            await resumeZajednoIfPreviouslyEnabled()
        }
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        if let outcome = pendingSeedOutcome {
            selectedTab = outcome.initialTab
            if outcome.simulateStorageUnavailable {
                enterSimulatedStorageUnavailableForUITest()
            } else if let banner = outcome.initialUndoBanner {
                showUndoBanner(banner)
            }
        }
        #endif
        // Only `reloadAll()` sets `isBootstrapped`, after the records and settings have loaded. A locked, failed or
        // unopened store never shows an empty Home, and defaults are never saved over real settings (`FD #32` FL-D2).
    }

    public func reloadAll() async {
        guard isProtectedDatabaseAvailableOnCurrentPlatform() else {
            return
        }
        _ = await reconnectPersistentStoreIfNeeded()
        guard canPersistUserWrites else {
            return
        }
        #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
        if firstLoadSimulation == .locked { return }
        #endif
        await replayPendingIntentSpoolIfAvailable()

        do {
            #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
            if firstLoadSimulation == .failed { throw StorageError.queryFailed("disk I/O error") }
            #endif
            async let prefsTask = service.loadPreferences()
            async let profileTask = service.fetchBabyProfile()
            async let homeTask = service.homeSnapshot()
            async let historyTask = service.fetchHistory(kind: nil)
            async let handoffTask = service.shiftHandoffSnapshot()
            async let checkup24hTask = service.checkupSnapshot(range: .last24Hours)
            async let checkup3dTask = service.checkupSnapshot(range: .lastThreeLocalDates)

            let (prefs, profile, homeSnap, events, handoffSnap, snap24, snap3d) = try await (
                prefsTask,
                profileTask,
                homeTask,
                historyTask,
                handoffTask,
                checkup24hTask,
                checkup3dTask
            )

            let loadedCareItems: [CareItem]
            let loadedCareEntries: [CareEntry]
            if let careService {
                async let itemsTask = careService.fetchItems(babyId: prefs.activeBabyId, includeArchived: true)
                async let entriesTask = careService.fetchEntries(
                    babyId: prefs.activeBabyId, itemId: nil, from: nil, to: nil)
                (loadedCareItems, loadedCareEntries) = try await (itemsTask, entriesTask)
            } else {
                loadedCareItems = []
                loadedCareEntries = []
            }

            let now = clock.now
            let tz = clock.timeZone

            preferences = prefs
            babyProfile = profile
            developmentalStage = RhythmEngine.developmentalStage(
                birthDateIso: profile.birthDateIso,
                manualStage: profile.manualStage,
                now: now,
                timeZone: tz
            )
            home = homeSnap
            history = events
            activeLoggedDaysCount = FeedbackPromptEligibility.countActiveLoggedDays(
                events: events,
                timeZone: tz
            )
            let monotonicSample = clock.monotonicSample()
            rhythmDays = RhythmEngine.computeSevenDayRhythm(
                events: events,
                activeSleep: homeSnap.activeSleep,
                now: now,
                timeZone: tz,
                babyId: prefs.activeBabyId,
                monotonic: monotonicSample
            )
            contextualInsights = ScienceCatalog.selectContextualInsights(
                events: events,
                activeSleep: homeSnap.activeSleep,
                activeFeed: homeSnap.activeFeed,
                now: now,
                timeZone: tz,
                babyId: prefs.activeBabyId
            )

            careItems = loadedCareItems
            let sortedCareEntries = loadedCareEntries.sorted { lhs, rhs in
                if lhs.recordedAtUtc != rhs.recordedAtUtc {
                    return lhs.recordedAtUtc > rhs.recordedAtUtc
                }
                return lhs.id.uuidString > rhs.id.uuidString
            }
            careEntries = sortedCareEntries
            var latestByItem: [UUID: CareEntry] = [:]
            for entry in sortedCareEntries where !entry.isDeleted {
                if latestByItem[entry.itemId] == nil {
                    latestByItem[entry.itemId] = entry
                }
            }
            latestCareEntryByItemId = latestByItem

            handoff = handoffSnap
            checkup24h = snap24
            checkup3d = snap3d

            if let repository {
                currentSchemaVersion = try? await repository.schemaVersion()
            } else {
                currentSchemaVersion = nil
            }

            if !prefs.momNotesEnabled {
                currentMomNote = nil
            }

            await liveActivity.sync(
                activeSleep: homeSnap.activeSleep,
                preferences: prefs,
                timeZone: tz,
                now: now,
                monotonic: monotonicSample
            )
            await feedLiveActivity.sync(
                activeFeed: homeSnap.activeFeed,
                preferences: prefs,
                timeZone: tz,
                now: now,
                monotonic: monotonicSample
            )

            #if canImport(WidgetKit) && os(iOS)
            WidgetCenter.shared.reloadAllTimelines()
            #endif
            notifyZajednoLocalMutationIfActive()

            if !isBootstrapped {
                isBootstrapped = true
                lastErrorMessage = nil  // An earlier failed first load is over.
                let schemaLabel = DiagnosticsFormatting.schemaVersionString(currentSchemaVersion)
                DiagnosticsManager.shared.lifecycle.info(
                    "AppStore bootstrap complete schema=\(schemaLabel, privacy: .private)"
                )
            }
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "reloadAll", error: error)
            // Before the first load a parent sees only the loading screen, so there every failure on an unlocked phone
            // has to offer a retry.
            let blocksFirstLoad = !isBootstrapped && isProtectedDatabaseAvailableOnCurrentPlatform()
            if blocksFirstLoad || !PendingIntentDispatcher.isDatabaseLockOrAccessError(error) {
                lastErrorMessage = l10n.errorMessage(for: error)
            }
        }
    }

    // MARK: - Navigation & Deep Links

    public func openScienceArticle(_ id: ScienceArticleID) {
        focusedScienceArticleId = id
        selectedTab = .science
    }

    public func clearFocusedScienceArticle() {
        focusedScienceArticleId = nil
    }

    // MARK: - Theme & First Home

    public func cycleQuickTheme(systemIsDark: Bool) async {
        guard canPersistUserWrites else { return }
        let nextOverride = ThemeResolver.toggledOverride(
            preferences: preferences, systemIsDark: systemIsDark, now: clock.now, timeZone: clock.timeZone
        )
        _ = await updatePreferences { prefs in prefs.quickThemeOverride = nextOverride }
        haptics.playSoftTick(enabled: preferences.hapticsEnabled)
    }

    public func markFirstLogSettleCompleted() async {
        pendingFirstLogSettle = false
        guard canPersistUserWrites, !preferences.hasPlayedFirstLogSettle else { return }
        _ = await updatePreferences { prefs in
            prefs.hasPlayedFirstLogSettle = true
        }
    }

    public func cancelPendingFirstLogSettle() {
        pendingFirstLogSettle = false
    }

    public var shouldShowFeedPadHint: Bool {
        preferences.hasCompletedOnboarding
            && !preferences.hasSeenFeedPadHint
            && history.isEmpty
            && home.activeFeed == nil
            && home.activeSleep == nil
    }

    public func markFeedPadHintSeen() async {
        guard canPersistUserWrites, !preferences.hasSeenFeedPadHint else { return }
        _ = await updatePreferences { prefs in
            prefs.hasSeenFeedPadHint = true
        }
    }

    public var shouldShowRitamConceptCHint: Bool { !preferences.hasSeenRitamConceptCHint }

    public func markRitamConceptCHintSeen() async {
        guard canPersistUserWrites, !preferences.hasSeenRitamConceptCHint else { return }
        _ = await updatePreferences { prefs in
            prefs.hasSeenRitamConceptCHint = true
        }
    }

    // MARK: - Core Logging Actions

    @discardableResult
    public func logFeed(offset: QuickTimeOffset, details: FeedDetails) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let shouldSettle = !preferences.hasPlayedFirstLogSettle && homeDanasSummary.isEmpty

        do {
            let savedEvent = try await service.logFeed(offset: offset, details: details)
            if details.method == .bottle, let volumeMl = details.volumeMl {
                await recordLastBottleVolumeMl(Double(volumeMl), from: savedEvent.id)
            }
            haptics.playFeedSaved(enabled: preferences.hapticsEnabled)
            let banner = UndoBannerState.created(savedEvent)
            showUndoBanner(banner)
            announceUndoBanner(banner)
            advanceMomNoteIfEnabled()
            await reloadAll()
            if shouldSettle { pendingFirstLogSettle = true }
            return true
        } catch {
            recordError(error, category: .storage, operation: "logFeed")
            return false
        }
    }

    @discardableResult
    public func logDiaper(offset: QuickTimeOffset, details: DiaperDetails) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let shouldSettle = !preferences.hasPlayedFirstLogSettle && homeDanasSummary.isEmpty

        do {
            let savedEvent = try await service.logDiaper(offset: offset, details: details)
            haptics.playDiaperSaved(enabled: preferences.hapticsEnabled)
            showUndoBanner(.created(savedEvent))
            announceUndoBanner(.created(savedEvent))
            advanceMomNoteIfEnabled()
            await reloadAll()
            if shouldSettle { pendingFirstLogSettle = true }
            return true
        } catch {
            recordError(error, category: .storage, operation: "logDiaper")
            return false
        }
    }

    @discardableResult
    public func logTummyTime(
        offset: QuickTimeOffset = .now,
        durationMinutes: Int = 3,
        note: String? = nil
    ) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let shouldSettle = !preferences.hasPlayedFirstLogSettle && homeDanasSummary.isEmpty

        do {
            let savedEvent = try await service.logTummyTime(
                offset: offset,
                details: TummyTimeDetails(durationMinutes: durationMinutes, note: note)
            )
            haptics.playLogCommit(enabled: preferences.hapticsEnabled)
            showUndoBanner(.created(savedEvent))
            postAccessibilityAnnouncement(l10n.undoCreatedBannerText, delayMilliseconds: 150)
            advanceMomNoteIfEnabled()
            await reloadAll()
            if shouldSettle { pendingFirstLogSettle = true }
            return true
        } catch {
            recordError(error, category: .storage, operation: "logTummyTime")
            return false
        }
    }

    // MARK: - Sleep Timer & Backfill

    @discardableResult
    public func startSleep(startedAtUtc: Date? = nil, tags: [SleepTag] = []) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let shouldSettle = !preferences.hasPlayedFirstLogSettle && homeDanasSummary.isEmpty

        do {
            let draft = try await service.startSleepTimer(startedAtUtc: startedAtUtc, tags: tags)
            DiagnosticsManager.shared.timers.info("Sleep timer started")
            haptics.playSleepStarted(enabled: preferences.hapticsEnabled)
            showUndoBanner(.sleepTimerStarted(draft))
            announceUndoBanner(.sleepTimerStarted(draft))
            await recordFeedbackFeatureUsed(.sleepTimer)
            await reloadAll()
            if shouldSettle { pendingFirstLogSettle = true }
            return true
        } catch {
            recordError(error, category: .timers, operation: "startSleep")
            return false
        }
    }

    @discardableResult
    public func updateActiveSleep(startedAtUtc: Date, tags: [SleepTag]) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }

        do {
            _ = try await service.updateActiveSleepDraft(startedAtUtc: startedAtUtc, tags: tags)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "updateActiveSleep")
            return false
        }
    }

    @discardableResult
    public func updateActiveSleepStart(startedAtUtc: Date) async -> Bool {
        let currentTags = home.activeSleep?.tags ?? []
        return await updateActiveSleep(startedAtUtc: startedAtUtc, tags: currentTags)
    }

    @discardableResult
    public func stopSleep(endedAtUtc: Date? = nil, note: String? = nil) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }

        do {
            let savedEvent = try await service.stopSleepTimer(endedAtUtc: endedAtUtc, note: note)
            DiagnosticsManager.shared.timers.info("Sleep timer stopped")
            haptics.playSleepStopped(enabled: preferences.hapticsEnabled)
            showUndoBanner(.created(savedEvent))
            announceUndoBanner(.created(savedEvent))
            advanceMomNoteIfEnabled()
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "stopSleep")
            return false
        }
    }

    public func discardSleep() async {
        guard canPersistUserWrites, !isSubmitting else { return }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let discardedDraft = home.activeSleep

        do {
            let restored = try await service.discardSleepTimer()
            DiagnosticsManager.shared.timers.info("Sleep timer discarded")
            if restored != nil {
                playUndoRewindHaptic()
            } else {
                haptics.playSoftTick(enabled: preferences.hapticsEnabled)
                if let discardedDraft {
                    showUndoBanner(.sleepTimerDiscarded(discardedDraft))
                    postAccessibilityAnnouncement(l10n.undoTimerDiscardedBannerText, delayMilliseconds: 150)
                }
            }
            await reloadAll()
        } catch {
            recordError(error, category: .timers, operation: "discardSleep")
        }
    }

    @discardableResult
    public func logCompletedSleep(
        startedAtUtc: Date,
        endedAtUtc: Date,
        tags: [SleepTag] = [],
        note: String? = nil
    ) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let shouldSettle = !preferences.hasPlayedFirstLogSettle && homeDanasSummary.isEmpty

        do {
            let savedEvent = try await service.logCompletedSleep(
                startedAtUtc: startedAtUtc,
                endedAtUtc: endedAtUtc,
                timeZone: clock.timeZone,
                tags: tags,
                note: note
            )
            haptics.playSleepStopped(enabled: preferences.hapticsEnabled)
            showUndoBanner(.created(savedEvent))
            announceUndoBanner(.created(savedEvent))
            advanceMomNoteIfEnabled()
            await reloadAll()
            if shouldSettle { pendingFirstLogSettle = true }
            return true
        } catch {
            recordError(error, category: .storage, operation: "logCompletedSleep")
            return false
        }
    }

    // MARK: - Dual-Side Nursing Timer

    @discardableResult
    public func startFeedTimer(side: BreastSide = .left, startedAtUtc: Date? = nil) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let shouldSettle = !preferences.hasPlayedFirstLogSettle && homeDanasSummary.isEmpty

        do {
            let draft = try await service.startFeedTimer(side: side, startedAtUtc: startedAtUtc)
            DiagnosticsManager.shared.timers.info("Feed timer started")
            haptics.playSleepStarted(enabled: preferences.hapticsEnabled)
            showUndoBanner(.feedTimerStarted(draft))
            announceUndoBanner(.feedTimerStarted(draft))
            await recordFeedbackFeatureUsed(.nursingTimer)
            await reloadAll()
            if shouldSettle { pendingFirstLogSettle = true }
            return true
        } catch {
            recordError(error, category: .timers, operation: "startFeedTimer")
            return false
        }
    }

    @discardableResult
    public func switchFeedTimerSide(to side: BreastSide) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }

        do {
            confirmStartCorrected(try await service.switchFeedTimerSide(to: side))
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "switchFeedTimerSide")
            return false
        }
    }

    @discardableResult
    public func togglePauseFeedTimer() async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }

        do {
            _ = try await service.togglePauseFeedTimer()
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "togglePauseFeedTimer")
            return false
        }
    }

    @discardableResult
    public func stopFeedTimer(note: String? = nil) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }

        do {
            let savedEvent = try await service.stopFeedTimer(note: note)
            DiagnosticsManager.shared.timers.info("Feed timer stopped")
            haptics.playFeedSaved(enabled: preferences.hapticsEnabled)
            let banner = UndoBannerState.created(savedEvent)
            showUndoBanner(banner)
            announceUndoBanner(banner)
            advanceMomNoteIfEnabled()
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .timers, operation: "stopFeedTimer")
            return false
        }
    }

    public func discardFeedTimer() async {
        guard canPersistUserWrites, !isSubmitting else { return }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }
        let discardedDraft = home.activeFeed

        do {
            let restored = try await service.discardFeedTimer()
            DiagnosticsManager.shared.timers.info("Feed timer discarded")
            if restored != nil {
                playUndoRewindHaptic()
            } else {
                haptics.playSoftTick(enabled: preferences.hapticsEnabled)
                if let discardedDraft {
                    showUndoBanner(.feedTimerDiscarded(discardedDraft))
                    postAccessibilityAnnouncement(l10n.undoTimerDiscardedBannerText, delayMilliseconds: 150)
                }
            }
            await reloadAll()
        } catch {
            recordError(error, category: .timers, operation: "discardFeedTimer")
        }
    }

    // MARK: - Edit / Soft Delete / Undo

    @discardableResult
    public func editEvent(
        id: UUID,
        occurredAtUtc: Date,
        payload: EventPayload
    ) async -> Bool {
        guard canPersistUserWrites, !isSubmitting else { return false }
        isSubmitting = true
        lastErrorMessage = nil
        defer { isSubmitting = false }

        let isImmediateEdit: Bool = {
            guard let existing = history.first(where: { $0.id == id }) else { return false }
            let elapsed = clock.now.timeIntervalSince(existing.createdAtUtc)
            return elapsed >= 0 && elapsed < 60
        }()

        do {
            _ = try await service.editEvent(
                id: id,
                occurredAtUtc: occurredAtUtc,
                payload: payload
            )
            if isImmediateEdit {
                await recordUXFriction(.immediateEdit)
            }
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            confirmEditSaved(id: id)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "editEvent")
            return false
        }
    }

    public func deleteEvent(id: UUID) async {
        guard canPersistUserWrites else { return }
        lastErrorMessage = nil
        do {
            let deleted = try await service.deleteEvent(id: id)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            showUndoBanner(.deleted(deleted))
            postAccessibilityAnnouncement(l10n.undoDeletedBannerText, delayMilliseconds: 150)
            await reloadAll()
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
        }
    }

    public func performUndo() async {
        guard canPersistUserWrites, let currentBanner = undoBanner, currentBanner.offersUndo else { return }
        let wasRapidUndo = undoToastState?.isRapidUndo(at: clock.now) ?? false
        undoDismissTask?.cancel()
        undoDismissTask = nil
        undoBanner = nil
        undoToastState = nil
        lastErrorMessage = nil

        do {
            switch currentBanner {
            case .created(let event):
                _ = try await service.deleteEvent(id: event.id)
                await restoreUsualBottle(undoing: event.id)
                playUndoRewindHaptic()
                if wasRapidUndo { await recordUXFriction(.rapidUndo) }
                postAccessibilityAnnouncement(l10n.undoCreatedVoiceOverAnnouncement)
                await reloadAll()
                if homeDanasSummary.isEmpty {
                    pendingFirstLogSettle = false
                }
            case .deleted(let event):
                _ = try await service.undoDeleteEvent(id: event.id)
                playUndoRewindHaptic()
                if wasRapidUndo { await recordUXFriction(.rapidUndo) }
                postAccessibilityAnnouncement(l10n.undoDeletedVoiceOverAnnouncement)
                await reloadAll()
            case .careCreated(let entry):
                if let careService {
                    _ = try await careService.softDeleteEntry(id: entry.id)
                }
                playUndoRewindHaptic()
                if wasRapidUndo { await recordUXFriction(.rapidUndo) }
                postAccessibilityAnnouncement(l10n.undoCreatedVoiceOverAnnouncement)
                await reloadAll()
            case .careDeleted(let entry):
                if let careService {
                    _ = try await careService.restoreEntry(id: entry.id)
                }
                playUndoRewindHaptic()
                if wasRapidUndo { await recordUXFriction(.rapidUndo) }
                postAccessibilityAnnouncement(l10n.undoDeletedVoiceOverAnnouncement)
                await reloadAll()
            case .sleepTimerDiscarded(let draft):
                try await service.restoreSleepTimer(draft)
                playUndoRewindHaptic()
                if wasRapidUndo { await recordUXFriction(.rapidUndo) }
                postAccessibilityAnnouncement(l10n.undoTimerRestoredVoiceOverAnnouncement)
                await reloadAll()
            case .feedTimerDiscarded(let draft):
                try await service.restoreFeedTimer(draft)
                playUndoRewindHaptic()
                if wasRapidUndo { await recordUXFriction(.rapidUndo) }
                postAccessibilityAnnouncement(l10n.undoTimerRestoredVoiceOverAnnouncement)
                await reloadAll()
            case .sleepTimerStarted, .feedTimerStarted:
                try await undoTimerStart(currentBanner, wasRapidUndo: wasRapidUndo)
            case .editSaved:
                break
            }
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
        }
    }

    public func undoLastDelete() async {
        await performUndo()
    }

    public func dismissUndoBanner() {
        undoDismissTask?.cancel()
        undoDismissTask = nil
        undoBanner = nil
        undoToastState = nil
    }

    public func pauseUndoTimer() {
        guard var state = undoToastState, !state.isPaused else { return }
        undoDismissTask?.cancel()
        undoDismissTask = nil
        state.pause(at: clock.now)
        undoToastState = state
    }

    public func resumeUndoTimer() {
        guard var state = undoToastState, state.isPaused, let banner = undoBanner else { return }
        let remaining = state.resume(at: clock.now)
        undoToastState = state
        scheduleUndoAutoDismiss(targetId: banner.id, seconds: remaining)
    }

    public func dismissMomNote() {
        currentMomNote = nil
    }

    public func dismissError() {
        lastErrorMessage = nil
    }

    // MARK: - Baby Profile & Preferences

    @discardableResult
    public func saveBabyProfile(_ profile: BabyProfile, playHaptic: Bool = true) async -> Bool {
        guard canPersistUserWrites else { return false }
        lastErrorMessage = nil
        do {
            _ = try await service.saveBabyProfile(profile)
            haptics.playSoftTick(enabled: playHaptic && preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "saveBabyProfile")
            return false
        }
    }

    @discardableResult
    public func updatePreferences(_ mutate: (inout UserPreferences) -> Void) async -> Bool {
        guard canPersistUserWrites else { return false }
        lastErrorMessage = nil
        var next = preferences
        mutate(&next)
        if next.sleepLiveActivityEnabled || next.feedLiveActivityEnabled {
            next.feedbackFeatureUsage.markUsed(.liveActivity)
        }
        if next.homeWidgetEnabled {
            next.feedbackFeatureUsage.markUsed(.homeWidget)
        }
        if next.lastBackupExportedAtUtc != nil {
            next.feedbackFeatureUsage.markUsed(.backup)
        }

        do {
            try await service.savePreferences(next)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "updatePreferences")
            return false
        }
    }

    // MARK: - Private Dnevna nega (Strictly Local-Only)

    @discardableResult
    public func createCareItem(
        name: String,
        category: CareCategory?,
        actionVerb: CareActionVerb,
        pediatricianNote: String?,
        isPinned: Bool,
        templateKey: CareTemplateKey?
    ) async -> CareItem? {
        guard canPersistUserWrites, let careService else { return nil }
        lastErrorMessage = nil
        do {
            let item = try await careService.createItem(
                babyId: preferences.activeBabyId,
                name: name,
                category: category,
                actionVerb: actionVerb,
                pediatricianNote: pediatricianNote,
                isPinned: isPinned,
                templateKey: templateKey
            )
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return item
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    @discardableResult
    public func updateCareItem(_ item: CareItem) async -> Bool {
        guard canPersistUserWrites, let careService else { return false }
        lastErrorMessage = nil
        do {
            _ = try await careService.updateItem(item)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "updateCareItem")
            return false
        }
    }

    @discardableResult
    public func setCareItemPinned(_ itemId: UUID, isPinned: Bool) async -> Bool {
        guard canPersistUserWrites, let careService else { return false }
        lastErrorMessage = nil
        do {
            _ = try await careService.setPinned(itemId, isPinned: isPinned)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "setCareItemPinned")
            return false
        }
    }

    @discardableResult
    public func setCareItemArchived(_ itemId: UUID, isArchived: Bool) async -> Bool {
        guard canPersistUserWrites, let careService else { return false }
        lastErrorMessage = nil
        do {
            _ = try await careService.setArchived(itemId, isArchived: isArchived)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "setCareItemArchived")
            return false
        }
    }

    @discardableResult
    public func logCareEntry(
        itemId: UUID,
        offset: QuickTimeOffset = .now,
        loggedByName: String? = nil,
        note: String? = nil,
        bypassDuplicateGuard: Bool = false
    ) async -> Result<CareEntry, Error> {
        guard canPersistUserWrites else {
            return .failure(StorageError.openFailed("Persistent storage unavailable"))
        }
        guard let careService else {
            return .failure(StorageError.careItemNotFound(itemId))
        }
        lastErrorMessage = nil
        let resolvedCaregiver = loggedByName ?? preferences.optionalCaregiverName
        do {
            let entry = try await careService.logEntry(
                itemId: itemId,
                offset: offset,
                loggedByName: resolvedCaregiver,
                note: note,
                bypassDuplicateGuard: bypassDuplicateGuard,
                idempotencyKey: nil
            )
            haptics.playLogCommit(enabled: preferences.hapticsEnabled)
            showUndoBanner(.careCreated(entry))
            postAccessibilityAnnouncement(l10n.undoCreatedBannerText, delayMilliseconds: 150)
            await reloadAll()
            return .success(entry)
        } catch let careError as CareValidationError {
            if case .recentDuplicateEntry = careError {
                return .failure(careError)
            }
            lastErrorMessage = l10n.errorMessage(for: careError)
            return .failure(careError)
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
            return .failure(error)
        }
    }

    @discardableResult
    public func editCareEntry(
        id: UUID,
        recordedAtUtc: Date,
        loggedByName: String?,
        note: String?
    ) async -> Bool {
        guard canPersistUserWrites, let careService else { return false }
        lastErrorMessage = nil
        do {
            _ = try await careService.editEntry(
                id: id,
                recordedAtUtc: recordedAtUtc,
                loggedByName: loggedByName,
                note: note
            )
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await reloadAll()
            return true
        } catch {
            recordError(error, category: .storage, operation: "editCareEntry")
            return false
        }
    }

    public func deleteCareEntry(id: UUID) async {
        guard canPersistUserWrites, let careService else { return }
        lastErrorMessage = nil
        do {
            let deletedEntry = try await careService.softDeleteEntry(id: id)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            showUndoBanner(.careDeleted(deletedEntry))
            postAccessibilityAnnouncement(l10n.undoDeletedBannerText)
            await reloadAll()
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
        }
    }

    // MARK: - Family Postcard ("Dnevna razglednica")

    public func generateFamilyPostcard(includeNickname: Bool = false) async -> (
        snapshot: FamilyPostcardSnapshot, text: String
    )? {
        lastErrorMessage = nil
        do {
            let snapshot = try await service.familyPostcardSnapshot()
            let now = clock.now
            let tz = clock.timeZone
            let locale = preferences.preferredLocale
            let nickname = includeNickname ? (babyProfile.nickname ?? preferences.optionalBabyNickname) : nil
            // One age format everywhere (ADR-031): the same world-day label Home and the postcard show.
            let ageLabel = babyProfile.birthDateIso.flatMap {
                SerbianFormatter.formatWorldDayLabel(birthDateIso: $0, now: now, timeZone: tz, locale: locale)
            }
            let text = FamilyPostcardFormatter.format(
                snapshot: snapshot,
                locale: locale,
                volumeUnit: babyProfile.volumeUnit,
                optionalNickname: nickname,
                optionalAgeLabel: ageLabel
            )
            return (snapshot, text)
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    // MARK: - Backup, Restore, Importers & Zero-PII Diagnostics

    public func prepareCSVExportFile(range: CheckupRange? = nil) async -> (result: CSVExportResult, fileURL: URL)? {
        lastErrorMessage = nil
        do {
            let result = try await service.exportCSV(range: range)
            let fileURL = try DatabaseLocator.writeTemporaryCSVFile(result)
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            return (result, fileURL)
        } catch {
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    public func prepareJSONBackupFile(passphrase: String?) async -> URL? {
        guard canPersistUserWrites, let repository else { return nil }
        lastErrorMessage = nil
        let previousPreferences = preferences
        do {
            let cleanPass = passphrase?.trimmingCharacters(in: .whitespacesAndNewlines)
            let hasPass = !(cleanPass ?? "").isEmpty
            let appVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"

            var updatedPreferences = previousPreferences
            updatedPreferences.lastBackupExportedAtUtc = clock.now
            if (try? await repository.savePreferences(updatedPreferences)) != nil {
                preferences = updatedPreferences
            }

            let data = try await JSONBackupCodec.exportBackup(
                from: repository,
                appVersion: appVersion,
                now: clock.now,
                passphrase: hasPass ? cleanPass : nil
            )

            DatabaseLocator.purgeTemporaryExportFiles()
            let fm = FileManager.default
            let dirURL = DatabaseLocator.exportTempDirectoryURL()
            var dirAttrs: [FileAttributeKey: Any] = [.posixPermissions: 0o700]
            #if os(iOS)
            dirAttrs[.protectionKey] = FileProtectionType.complete
            #endif
            try fm.createDirectory(at: dirURL, withIntermediateDirectories: true, attributes: dirAttrs)

            let dateTag = CheckupSnapshotDateFormatting.isoDate(from: clock.now, in: clock.timeZone)
            let ext = hasPass ? "mrbak" : "json"
            let fileURL = dirURL.appendingPathComponent("mali-ritam-backup-\(dateTag).\(ext)", isDirectory: false)
            try data.write(to: fileURL, options: [.atomic])

            var excludedURL = fileURL
            var values = URLResourceValues()
            values.isExcludedFromBackup = true
            try? excludedURL.setResourceValues(values)

            #if os(iOS)
            try? fm.setAttributes([.protectionKey: FileProtectionType.complete], ofItemAtPath: fileURL.path)
            #endif

            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            DiagnosticsManager.shared.backup.info("JSON backup file prepared encrypted=\(hasPass, privacy: .public)")
            return fileURL
        } catch {
            if preferences.lastBackupExportedAtUtc != previousPreferences.lastBackupExportedAtUtc {
                if (try? await repository.savePreferences(previousPreferences)) != nil {
                    preferences = previousPreferences
                }
            }
            DiagnosticsManager.shared.logError(.backup, operation: "prepareJSONBackupFile", error: error)
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    public func previewJSONBackup(
        data: Data,
        passphrase: String?,
        mode: BackupRestoreMode
    ) throws -> DecodedBackupPreview {
        try JSONBackupCodec.decodeAndValidate(
            data,
            passphrase: passphrase,
            mode: mode,
            now: clock.now,
            timeZone: clock.timeZone
        )
    }

    @discardableResult
    public func restoreJSONBackup(
        _ preview: DecodedBackupPreview,
        mode: BackupRestoreMode
    ) async -> BackupRestoreResult? {
        guard canPersistUserWrites, let repository else { return nil }
        lastErrorMessage = nil
        do {
            let result = try await JSONBackupCodec.applyRestore(
                preview,
                mode: mode,
                to: repository,
                widgetProjectionStore: WidgetProjectionStore()
            )
            DiagnosticsManager.shared.backup.info(
                "JSON backup restored events=\(result.restoredEvents, privacy: .private) careItems=\(result.restoredCareItems, privacy: .private) careEntries=\(result.restoredCareEntries, privacy: .private)"
            )
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await markFirstLogSettleSeenFromImportIfNeeded(importedEventCount: result.restoredEvents)
            await reloadAll()
            return result
        } catch {
            DiagnosticsManager.shared.logError(.backup, operation: "restoreJSONBackup", error: error)
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    public func previewLegacyWebImport(
        data: Data,
        options: LegacyWebImportOptions
    ) async throws -> LegacyWebImportPreview {
        let existingIds: Set<String>
        if let repository {
            existingIds = try await repository.fetchExistingLegacySourceIds(babyId: preferences.activeBabyId)
        } else {
            existingIds = []
        }
        return try LegacyWebImporter.prepareImport(
            from: data,
            options: options,
            existingLegacySourceIds: existingIds,
            existingCareItems: careItems,
            existingCareEntries: careEntries,
            targetBabyId: preferences.activeBabyId,
            timeZone: clock.timeZone,
            now: clock.now
        )
    }

    @discardableResult
    public func commitLegacyWebImport(_ preview: LegacyWebImportPreview) async -> ImportedBatchResult? {
        guard canPersistUserWrites, let repository else { return nil }
        lastErrorMessage = nil
        do {
            let result = try await LegacyWebImporter.commitImport(
                preview,
                into: repository,
                failOnInvalidRows: false
            )
            try? await service.syncWidgetProjection()
            DiagnosticsManager.shared.importer.info(
                "Legacy web import committed insertedEvents=\(result.insertedEvents, privacy: .private) insertedCare=\(result.insertedCareEntries, privacy: .private)"
            )
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await markFirstLogSettleSeenFromImportIfNeeded(importedEventCount: result.insertedEvents)
            await reloadAll()
            return result
        } catch {
            DiagnosticsManager.shared.logError(.importer, operation: "commitLegacyWebImport", error: error)
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    public func previewExternalCSVImport(data: Data) async throws -> CSVImportPreview {
        let existingIds: Set<String>
        if let repository {
            existingIds = try await repository.fetchExistingLegacySourceIds(babyId: preferences.activeBabyId)
        } else {
            existingIds = []
        }
        return try NaraHuckleberryCSVImporter.prepareImport(
            from: data,
            existingLegacySourceIds: existingIds,
            targetBabyId: preferences.activeBabyId,
            defaultTimeZone: clock.timeZone,
            now: clock.now
        )
    }

    @discardableResult
    public func commitExternalCSVImport(_ preview: CSVImportPreview) async -> ImportedBatchResult? {
        guard canPersistUserWrites, let repository else { return nil }
        lastErrorMessage = nil
        do {
            let result = try await NaraHuckleberryCSVImporter.commitImport(preview, into: repository)
            try? await service.syncWidgetProjection()
            DiagnosticsManager.shared.importer.info(
                "External CSV import committed insertedEvents=\(result.insertedEvents, privacy: .private)"
            )
            haptics.playSoftTick(enabled: preferences.hapticsEnabled)
            await markFirstLogSettleSeenFromImportIfNeeded(importedEventCount: result.insertedEvents)
            await reloadAll()
            return result
        } catch {
            DiagnosticsManager.shared.logError(.importer, operation: "commitExternalCSVImport", error: error)
            lastErrorMessage = l10n.errorMessage(for: error)
            return nil
        }
    }

    public func buildZeroPIIDiagnosticBundle() -> String {
        let activeEventsCount = history.filter { !$0.isDeleted }.count
        let activeCareItemsCount = careItems.filter { !$0.isArchived }.count
        let activeCareEntriesCount = careEntries.filter { !$0.isDeleted }.count

        return DiagnosticsManager.shared.buildZeroPIIDiagnosticBundle(
            preferences: preferences,
            schemaVersion: currentSchemaVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount
        )
    }

    public func prepareZeroPIIDiagnosticBundle() async -> String {
        let activeEventsCount = history.filter { !$0.isDeleted }.count
        let activeCareItemsCount = careItems.filter { !$0.isArchived }.count
        let activeCareEntriesCount = careEntries.filter { !$0.isDeleted }.count

        return await DiagnosticsManager.shared.prepareZeroPIIDiagnosticBundle(
            preferences: preferences,
            schemaVersion: currentSchemaVersion,
            activeEventsCount: activeEventsCount,
            activeCareItemsCount: activeCareItemsCount,
            activeCareEntriesCount: activeCareEntriesCount
        )
    }

    public func eraseAllLocalData() async {
        guard canPersistUserWrites else { return }
        lastErrorMessage = nil
        undoDismissTask?.cancel()
        undoDismissTask = nil
        undoBanner = nil
        currentMomNote = nil

        do {
            await stopZajednoBeforeErase()
            try await service.eraseAllData()
            DatabaseLocator.purgeTemporaryExportFiles()
            DatabaseLocator.purgeVisualExportTempFiles()
            DatabaseLocator.purgeDiagnosticsFiles()
            pendingFirstLogSettle = false
            await liveActivity.endAll()
            await feedLiveActivity.endAll()
            DiagnosticsManager.shared.storage.info("All local data erased")
            selectedTab = .home
            focusedScienceArticleId = nil
            pendingOpenWeeklyCompare = false
            historyFilter = .all
            dismissUndoBanner()
            await reloadAll()
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "eraseAllLocalData", error: error)
            lastErrorMessage = l10n.errorMessage(for: error)
        }
    }

    // MARK: - Private Helpers

    func updateStorageConnectionState(_ nextState: StorageConnectionState) {
        storageConnectionState = nextState
        if !nextState.allowsUserWrites {
            currentSchemaVersion = nil
            dismissUndoBanner()
        }
    }

    #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
    func enterSimulatedStorageUnavailableForUITest() {
        updateStorageConnectionState(.unavailable)
    }
    #endif

    private func markFirstLogSettleSeenFromImportIfNeeded(importedEventCount: Int) async {
        guard importedEventCount >= 1 else { return }
        pendingFirstLogSettle = false
        guard let loaded = try? await service.loadPreferences(), !loaded.hasPlayedFirstLogSettle else {
            return
        }
        var updated = loaded
        updated.hasPlayedFirstLogSettle = true
        try? await service.savePreferences(updated)
    }

    func setSubmitting(_ value: Bool) {
        isSubmitting = value
    }

    func recordError(_ error: Error, category: DiagnosticCategory, operation: String) {
        DiagnosticsManager.shared.logError(category, operation: operation, error: error)
        lastErrorMessage = l10n.errorMessage(for: error)
        Task { await recordUXFriction(.appError) }
    }

    private func playUndoRewindHaptic() {
        haptics.playUndoRewind(enabled: preferences.hapticsEnabled)
    }

    private func advanceMomNoteIfEnabled() {
        guard preferences.momNotesEnabled else {
            currentMomNote = nil
            return
        }
        currentMomNote = MomSupportCatalog.note(forIndex: momNoteIndex)
        momNoteIndex += 1
    }

    private var isVoiceOverOrAccessibilityContentSize: Bool {
        #if canImport(UIKit)
        return UIAccessibility.isVoiceOverRunning
            || UIApplication.shared.preferredContentSizeCategory.isAccessibilityCategory
        #else
        return false
        #endif
    }

    func showUndoBanner(_ state: UndoBannerState) {
        // A timer start or a saved edit is never part of a "×2" run of logs.
        let existingToast = undoBanner?.isTimerStart == true || undoBanner?.offersUndo == false ? nil : undoToastState
        undoBanner = state
        let nextToast = UndoToastState.present(
            existing: existingToast,
            targetId: state.id,
            now: clock.now,
            isVoiceOverOrAX: isVoiceOverOrAccessibilityContentSize
        )
        undoToastState = nextToast
        scheduleUndoAutoDismiss(targetId: state.id, seconds: nextToast.remainingSeconds)
        closeStartPillAfterItsMinute(state)
    }

    private func scheduleUndoAutoDismiss(targetId: UUID, seconds: Double) {
        undoDismissTask?.cancel()
        undoDismissTask = Task { @MainActor [weak self] in
            if seconds > 0 {
                try? await Task.sleep(for: .seconds(seconds))
            }
            guard !Task.isCancelled else { return }
            if self?.undoBanner?.id == targetId {
                self?.undoBanner = nil
                self?.undoToastState = nil
            }
        }
    }

    func mutatePreferencesInMemory(_ mutate: (inout UserPreferences) -> Void) {
        mutate(&preferences)
    }

    func postAccessibilityAnnouncement(_ text: String, delayMilliseconds: UInt64 = 0) {
        announcementTask?.cancel()
        if delayMilliseconds == 0 {
            postHighPriorityAnnouncement(text)
            return
        }
        announcementTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(delayMilliseconds))
            guard !Task.isCancelled else { return }
            self?.postHighPriorityAnnouncement(text)
        }
    }

    private func postHighPriorityAnnouncement(_ text: String) {
        var attributed = AttributedString(text)
        attributed.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(attributed).post()
    }
}

private enum CheckupSnapshotDateFormatting {
    static func isoDate(from date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(
            format: "%04d-%02d-%02d",
            comps.year ?? 1970,
            comps.month ?? 1,
            comps.day ?? 1
        )
    }
}
