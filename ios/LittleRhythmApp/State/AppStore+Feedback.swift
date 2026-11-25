import Foundation
import LittleRhythmCore

extension AppStore {
    private static let defaultFeedbackBoardURLString = "https://littlerhythm.app/feedback"

    /// Resolves `[FEEDBACK_BOARD_URL]` from Info.plist (`LittleRhythmFeedbackBoardURL`),
    /// falling back safely to `https://littlerhythm.app/feedback` with zero force unwraps.
    public var feedbackBoardURL: URL? {
        if let raw = Bundle.main.object(forInfoDictionaryKey: "LittleRhythmFeedbackBoardURL") as? String {
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if !trimmed.isEmpty,
                !trimmed.contains("$("),
                !trimmed.contains("[FEEDBACK_BOARD_URL]"),
                let configured = URL(string: trimmed),
                configured.scheme?.lowercased() == "https",
                let host = configured.host,
                !host.isEmpty
            {
                return configured
            }
        }
        return URL(string: Self.defaultFeedbackBoardURLString)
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
            timeZone: currentTimeZone
        )
    }

    public func announceFeedbackCopied() {
        postAccessibilityAnnouncement(l10n.feedbackCopiedConfirmation)
    }
}
