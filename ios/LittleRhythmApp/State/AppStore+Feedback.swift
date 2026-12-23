import Foundation
import LittleRhythmCore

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
        guard canPersistUserWrites, !preferences.hasDismissedHomeFeedbackPrompt else { return }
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

    /// Strictly O(1) check: true only when `>= 14` native active days, `09:00..<20:00` daytime,
    /// no active timers, and `>= 30` days since the last encrypted export or dismissal (`ADR-032`).
    public func shouldShowHomeBackupReminderCard(at now: Date) -> Bool {
        BackupReminderEligibility.isEligible(
            BackupReminderInput(
                activeLoggedDays: activeLoggedDaysCount,
                now: now,
                timeZone: currentTimeZone,
                hasActiveTimers: home.activeSleep != nil || home.activeFeed != nil,
                lastBackupExportedAtUtc: preferences.lastBackupExportedAtUtc,
                backupReminderDismissedAtUtc: preferences.backupReminderDismissedAtUtc
            )
        )
    }

    /// Calmly snoozes the daytime Home backup reminder for 30 days.
    public func dismissHomeBackupReminder(at now: Date? = nil) async {
        let timestamp = now ?? clock.now
        await persistPreferencesMutation(operation: "dismissHomeBackupReminder") {
            $0.backupReminderDismissedAtUtc = timestamp
        }
    }

    /// Records a single boolean feature-usage flag locally with zero timestamps, zero PII,
    /// and atomic read-merge-write against SQLite to prevent concurrent preference races.
    public func recordFeedbackFeatureUsed(_ flag: FeedbackFeatureFlag) async {
        guard canPersistUserWrites else { return }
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
        case .postcard, .settings, .careManagement, .backupImport, .historyImport, .feedback, nil:
            break
        }
    }

    /// Builds the opt-in, user-previewed, strictly zero-PII anonymous feature summary.
    public func buildAnonymousFeatureSummary() -> AnonymousFeatureSummary {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return AnonymousFeatureSummary.build(
            appVersion: "\(version) (\(build))",
            preferences: preferences,
            events: history,
            activeTimers: FeedbackActiveTimers(
                hasActiveSleep: home.activeSleep != nil,
                hasActiveFeed: home.activeFeed != nil
            ),
            timeZone: currentTimeZone,
            now: clock.now
        )
    }

    public func announceFeedbackCopied() {
        postAccessibilityAnnouncement(l10n.feedbackCopiedConfirmation)
    }

    private func persistPreferencesMutation(
        operation: String,
        _ mutate: (inout UserPreferences) -> Void
    ) async {
        guard canPersistUserWrites else { return }
        mutatePreferencesInMemory(mutate)
        do {
            var persisted = try await service.loadPreferences()
            mutate(&persisted)
            try await service.savePreferences(persisted)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: operation, error: error)
        }
    }

    public func recordLastBottleVolumeMl(_ rawVolumeMl: Double, from eventID: UUID) async {
        usualBottleChange = UsualBottleChange(eventID: eventID, volumeMl: rawVolumeMl, preferences: preferences)
        guard let change = usualBottleChange else { return }
        await persistPreferencesMutation(operation: "recordLastBottleVolumeMl") { change.apply(to: &$0) }
    }

    /// Undo of a new bottle: the usual amount goes back to what it was before that bottle.
    func restoreUsualBottle(undoing eventID: UUID) async {
        guard let change = usualBottleChange, change.eventID == eventID else { return }
        usualBottleChange = nil
        await persistPreferencesMutation(operation: "restoreUsualBottle") { change.revert(in: &$0) }
    }

    public func recordUXFriction(_ kind: UXFrictionKind, at now: Date? = nil) async {
        let timestamp = now ?? clock.now
        let timeZone = currentTimeZone
        await persistPreferencesMutation(operation: "recordUXFriction") {
            $0.uxFrictionTracker.record(kind, at: timestamp, timeZone: timeZone)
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
        let totals = preferences.uxFrictionTracker.totals(asOf: now, timeZone: currentTimeZone)
        let daysSinceLastPrompt = preferences.lastReviewPromptedDayEpoch.map {
            max(0, UXFrictionTracker.localDayEpoch(for: now, timeZone: currentTimeZone) - $0)
        }
        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        return ReviewPromptEligibility.isEligible(
            ReviewPromptInput(
                activeLoggedDays: activeLoggedDaysCount, totalActiveEvents: totalActiveEvents,
                now: now, timeZone: currentTimeZone,
                hasActiveTimers: home.activeSleep != nil || home.activeFeed != nil,
                hoursSinceLastFrictionOrError: totals.hoursSinceLastFriction(at: now),
                daysSinceLastPrompt: daysSinceLastPrompt,
                lastPromptedVersion: preferences.lastReviewPromptedVersion,
                currentVersion: currentVersion, isTestFlightOrDebug: isTestFlightOrDebug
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
