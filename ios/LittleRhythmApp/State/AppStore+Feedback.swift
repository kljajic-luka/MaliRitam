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

    /// True only when `>= 3` active logged days, `09:00..<20:00` local daytime, and never dismissed/opened.
    public func shouldShowHomeFeedbackCard(at now: Date) -> Bool {
        FeedbackPromptEligibility.isEligible(
            events: history,
            preferences: preferences,
            now: now,
            timeZone: currentTimeZone
        )
    }

    /// Permanently dismisses the gentle one-time Home feedback card.
    public func dismissHomeFeedbackPrompt() async {
        guard !preferences.hasDismissedHomeFeedbackPrompt else { return }
        _ = await updatePreferences { prefs in
            prefs.hasDismissedHomeFeedbackPrompt = true
        }
    }

    /// Records a single boolean feature-usage flag locally with zero timestamps or PII.
    /// No-ops immediately once already `true` to avoid redundant SQLite writes.
    public func recordFeedbackFeatureUsed(_ flag: FeedbackFeatureFlag) async {
        var next = preferences
        guard next.feedbackFeatureUsage.markUsed(flag) else { return }
        do {
            try await service.savePreferences(next)
            setPreferencesSnapshot(next)
        } catch {
            DiagnosticsManager.shared.logError(.storage, operation: "recordFeedbackFeatureUsed", error: error)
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
            hasActiveSleepDraft: home.activeSleep != nil,
            hasActiveFeedDraft: home.activeFeed != nil,
            timeZone: currentTimeZone
        )
    }

    public func announceFeedbackCopied() {
        postAccessibilityAnnouncement(l10n.feedbackCopiedConfirmation)
    }
}
