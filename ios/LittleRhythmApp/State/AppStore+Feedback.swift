import Foundation
import LittleRhythmCore
import SwiftUI

extension AppStore {
    private static let defaultFeedbackBoardURLString = "https://maliritam.com/feedback"

    /// Resolves `[FEEDBACK_BOARD_URL]` from Info.plist (`LittleRhythmFeedbackBoardURL`),
    /// falling back safely to `https://maliritam.com/feedback` with zero force unwraps.
    public var feedbackBoardURL: URL? {
        LittleRhythmPublicLinks.resolveFeedbackBoardURL(
            rawInfoPlistValue: Bundle.main.object(forInfoDictionaryKey: "LittleRhythmFeedbackBoardURL") as? String,
            fallbackURLString: Self.defaultFeedbackBoardURLString
        )
    }

    /// Resolves the App Store `?action=write-review` URL from `Info.plist` (`LittleRhythmAppStoreID`).
    /// Returns `nil` until a numeric App Store ID is configured so TestFlight never shows a dead link.
    public var appStoreWriteReviewURL: URL? {
        LittleRhythmPublicLinks.appStoreWriteReviewURL(
            rawAppStoreID: Bundle.main.object(forInfoDictionaryKey: "LittleRhythmAppStoreID") as? String
        )
    }

    /// Strictly O(1) check: true only when `>= 3` cached active logged days, `09:00..<20:00` daytime,
    /// and never dismissed or opened before.
    public func shouldShowHomeFeedbackCard(at now: Date) -> Bool {
        FeedbackPromptEligibility.isEligible(
            activeLoggedDays: activeLoggedDaysCount,
            now: now,
            timeZone: currentTimeZone,
            hasDismissedOrOpened: preferences.hasDismissedHomeFeedbackPrompt
        )
    }

    /// Permanently dismisses the gentle one-time Home feedback card without duplicate SQLite writes.
    public func dismissHomeFeedbackPrompt() async {
        guard !preferences.hasDismissedHomeFeedbackPrompt else { return }
        mutatePreferencesInMemory { $0.hasDismissedHomeFeedbackPrompt = true }
        do {
            var persisted = try await service.loadPreferences()
            guard !persisted.hasDismissedHomeFeedbackPrompt else { return }
            persisted.hasDismissedHomeFeedbackPrompt = true
            try await service.savePreferences(persisted)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "dismissHomeFeedbackPrompt", error: error)
        }
    }

    /// Records a single boolean feature-usage flag locally with zero timestamps, zero PII,
    /// and atomic read-merge-write against SQLite to prevent concurrent preference races.
    public func recordFeedbackFeatureUsed(_ flag: FeedbackFeatureFlag) async {
        var didChangeInMemory = false
        mutatePreferencesInMemory { prefs in
            didChangeInMemory = prefs.feedbackFeatureUsage.markUsed(flag)
        }
        guard didChangeInMemory else { return }
        do {
            var persisted = try await service.loadPreferences()
            guard persisted.feedbackFeatureUsage.markUsed(flag) else { return }
            try await service.savePreferences(persisted)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "recordFeedbackFeatureUsed", error: error)
        }
    }

    public func recordTabVisit(_ tab: MainTab) {
        switch tab {
        case .rhythm:
            Task { await recordFeedbackFeatureUsed(.ritam) }
        case .science:
            Task { await recordFeedbackFeatureUsed(.nauka) }
        case .home, .history:
            break
        }
    }

    public func recordUtilitySheetVisit(_ sheet: UtilitySheetKind?) {
        switch sheet {
        case .handoff:
            Task { await recordFeedbackFeatureUsed(.handoff) }
        case .checkup:
            Task { await recordFeedbackFeatureUsed(.checkup) }
        case .postcard, .settings, .careManagement, .backupImport, .feedback, nil:
            break
        }
    }

    /// Builds the opt-in, user-previewed, strictly zero-PII anonymous feature summary.
    public func buildAnonymousFeatureSummary() -> AnonymousFeatureSummary {
        let now = clock.now
        let timeZone = currentTimeZone
        return AnonymousFeatureSummary.build(
            appVersion: FeedbackDeviceEnvironment.currentAppVersionBuild(),
            preferences: preferences,
            events: history,
            activeTimers: FeedbackActiveTimers(
                hasActiveSleep: home.activeSleep != nil,
                hasActiveFeed: home.activeFeed != nil
            ),
            timeZone: timeZone,
            now: now,
            uxFrictionOverride: uxFrictionTracker.totals(asOf: now, timeZone: timeZone)
        )
    }

    /// Builds the opt-in, strictly zero-PII device footer previewed in full before sending (`16.11`).
    public func buildFeedbackDeviceFooter(
        dynamicTypeSize: DynamicTypeSize,
        reduceMotion: Bool,
        resolvedTheme: ResolvedTheme
    ) -> FeedbackDeviceFooter {
        FeedbackDeviceEnvironment.buildFooter(
            dynamicTypeSize: dynamicTypeSize,
            reduceMotion: reduceMotion,
            resolvedTheme: resolvedTheme
        )
    }

    public func announceFeedbackCopied() {
        postAccessibilityAnnouncement(l10n.feedbackCopiedConfirmation)
    }

    public func announceAnonymousSummaryCopied() {
        postAccessibilityAnnouncement(l10n.settingsAnonymousSummaryCopied)
    }

    func resetUXFrictionTrackerInMemory() {
        replaceUXFrictionTrackerInMemory(UXFrictionTracker())
    }

    func syncUXFrictionStoreAfterReload(
        legacyPreferences: UserPreferences,
        at now: Date,
        timeZone: TimeZone
    ) async {
        guard let uxFrictionStore else {
            if uxFrictionTracker.isEmpty && !legacyPreferences.uxFrictionTracker.isEmpty {
                replaceUXFrictionTrackerInMemory(legacyPreferences.uxFrictionTracker)
            }
            return
        }
        if !legacyPreferences.uxFrictionTracker.isEmpty {
            do {
                let merged = try await uxFrictionStore.mergeLegacyIfNeeded(
                    legacyPreferences.uxFrictionTracker,
                    asOf: now,
                    timeZone: timeZone
                )
                replaceUXFrictionTrackerInMemory(merged)
                await persistPreferencesMutation(operation: "clearLegacyUXFriction") {
                    $0.uxFrictionTracker = UXFrictionTracker()
                }
                return
            } catch {
                DiagnosticsManager.shared.logError(.storage, operation: "mergeLegacyUXFriction", error: error)
            }
        }
        let loaded = await uxFrictionStore.load()
        replaceUXFrictionTrackerInMemory(loaded)
    }

    private func persistPreferencesMutation(
        operation: String,
        _ mutate: (inout UserPreferences) -> Void
    ) async {
        mutatePreferencesInMemory(mutate)
        do {
            var persisted = try await service.loadPreferences()
            mutate(&persisted)
            try await service.savePreferences(persisted)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: operation, error: error)
        }
    }

    public func recordLastBottleVolumeMl(_ rawVolumeMl: Double) async {
        let clamped = UserPreferences.clampedBottleVolumeMl(rawVolumeMl)
        guard preferences.lastBottleVolumeMl != clamped else { return }
        await persistPreferencesMutation(operation: "recordLastBottleVolumeMl") { $0.lastBottleVolumeMl = clamped }
    }

    /// Persists rolling 14-day aggregate friction signals to private `UXFrictionCounters.json` (`ADR-032`).
    public func recordUXFriction(_ kind: UXFrictionKind, at now: Date? = nil) async {
        let timestamp = now ?? clock.now
        let timeZone = currentTimeZone
        mutateUXFrictionTrackerInMemory {
            $0.record(kind, at: timestamp, timeZone: timeZone)
        }
        guard let uxFrictionStore else { return }
        do {
            let persisted = try await uxFrictionStore.record(kind, at: timestamp, timeZone: timeZone)
            replaceUXFrictionTrackerInMemory(persisted)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "recordUXFriction", error: error)
        }
    }

    public func recordSheetAbandonment(dwellSeconds: Double) {
        guard dwellSeconds > 2.5 else { return }
        Task { await recordUXFriction(.sheetAbandon) }
    }

    public func recordDoubleTapDebounce() {
        Task { await recordUXFriction(.doubleTapDebounce) }
    }

    public static var isTestFlightOrDebugBuild: Bool {
        #if DEBUG
        return true
        #else
        return Bundle.main.appStoreReceiptURL?.lastPathComponent == "sandboxReceipt"
        #endif
    }

    public func shouldRequestAppStoreReview(
        at now: Date,
        isTestFlightOrDebug: Bool = AppStore.isTestFlightOrDebugBuild
    ) -> Bool {
        let totalActiveEvents = ReviewPromptEligibility.countNativeActiveEvents(history)
        let totals = uxFrictionTracker.totals(asOf: now, timeZone: currentTimeZone)
        let daysSinceLastPrompt = preferences.lastReviewPromptedDayEpoch.map {
            max(0, UXFrictionTracker.localDayEpoch(for: now, timeZone: currentTimeZone) - $0)
        }
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        return ReviewPromptEligibility.isEligible(
            ReviewPromptInput(
                activeLoggedDays: activeLoggedDaysCount,
                totalActiveEvents: totalActiveEvents,
                now: now,
                timeZone: currentTimeZone,
                hasActiveTimers: home.activeSleep != nil || home.activeFeed != nil,
                hoursSinceLastFrictionOrError: totals.hoursSinceLastFriction(at: now),
                recentRapidUndoCount: totals.rapidUndoCount,
                daysSinceLastPrompt: daysSinceLastPrompt,
                lastPromptedVersion: preferences.lastReviewPromptedVersion,
                currentVersion: currentVersion,
                isTestFlightOrDebug: isTestFlightOrDebug
            )
        )
    }

    public func recordAppStoreReviewPrompted(at now: Date? = nil) async {
        let timestamp = now ?? clock.now
        let dayEpoch = UXFrictionTracker.localDayEpoch(for: timestamp, timeZone: currentTimeZone)
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        await persistPreferencesMutation(operation: "recordAppStoreReviewPrompted") {
            $0.lastReviewPromptedDayEpoch = dayEpoch
            $0.lastReviewPromptedVersion = currentVersion
        }
    }
}
