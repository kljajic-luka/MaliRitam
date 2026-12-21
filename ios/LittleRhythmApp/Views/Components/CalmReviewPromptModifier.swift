import LittleRhythmCore
import StoreKit
import SwiftUI

/// Ethical, zero-sentiment-gating daytime StoreKit review trigger (`ADR-025`, Guidelines 5.6.1 / 3.2.2 / 5.6.3).
/// Waits 2.0 s after a calm settled Ritam visit or completed daytime log, re-verifies `ReviewPromptEligibility`,
/// active scene, zero open sheets/timers/errors, records prompt cooldown metadata, and calls `requestReview()`.
struct CalmReviewPromptModifier: ViewModifier {
    let store: AppStore
    let hasOpenSheet: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.requestReview) private var requestReview

    @State private var reviewPromptTask: Task<Void, Never>?

    private var isCalmForReviewPrompt: Bool {
        scenePhase == .active
            && !hasOpenSheet
            && store.lastErrorMessage == nil
            && store.isBootstrapped
            && store.preferences.hasCompletedOnboarding
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase != .active { cancelPendingReviewPrompt() }
            }
            .onChange(of: hasOpenSheet) { _, isPresented in
                if isPresented { cancelPendingReviewPrompt() }
            }
            .onChange(of: store.selectedTab) { _, nextTab in
                if nextTab == .rhythm, store.rhythmDays.contains(where: \.hasAnyRecords) {
                    scheduleCalmReviewPromptIfEligible()
                } else {
                    cancelPendingReviewPrompt()
                }
            }
            .onChange(of: store.undoBanner) { _, nextBanner in
                switch nextBanner {
                case .created, .careCreated:
                    scheduleCalmReviewPromptIfEligible()
                case .deleted, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded, .sleepTimerStarted,
                    .feedTimerStarted, .editSaved:
                    cancelPendingReviewPrompt()
                case nil:
                    break
                }
            }
            .onDisappear { cancelPendingReviewPrompt() }
    }

    private func cancelPendingReviewPrompt() {
        reviewPromptTask?.cancel()
        reviewPromptTask = nil
    }

    private func scheduleCalmReviewPromptIfEligible() {
        cancelPendingReviewPrompt()
        guard store.isBootstrapped,
            store.preferences.hasCompletedOnboarding,
            store.shouldRequestAppStoreReview(at: store.clock.now)
        else {
            return
        }
        reviewPromptTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard !Task.isCancelled, isCalmForReviewPrompt else { return }
            let now = store.clock.now
            guard store.shouldRequestAppStoreReview(at: now) else { return }
            await store.recordAppStoreReviewPrompted(at: now)
            guard !Task.isCancelled, isCalmForReviewPrompt else { return }
            requestReview()
        }
    }
}

extension View {
    func calmDaytimeReviewPrompt(store: AppStore, hasOpenSheet: Bool) -> some View {
        modifier(CalmReviewPromptModifier(store: store, hasOpenSheet: hasOpenSheet))
    }
}
