import Foundation
import RhythmDomain

/// Poništi on a fresh timer start (`ADR-042` decision 4, bedside spec §5): discards that timer and no other.
/// The running timer may already have ended or been replaced (a partner's earlier start, the Lock Screen).
extension EventService {
    /// Returns `false`, changing nothing, when the running sleep is no longer `draftId`.
    public func undoSleepStart(draftId: UUID) async throws -> Bool {
        guard try await repository.discardActiveSleepDraft(ifId: draftId, at: clock.now) else { return false }
        try? await syncWidgetProjection()
        CoreDiagnosticsLog.sleepTimerDiscarded(restoredPrevious: false)
        return true
    }

    /// Returns `false`, changing nothing, when the running nursing timer is no longer `draftId`.
    public func undoFeedStart(draftId: UUID) async throws -> Bool {
        guard try await repository.discardActiveFeedDraft(ifId: draftId, at: clock.now) else { return false }
        CoreDiagnosticsLog.feedTimerDiscarded(restoredPrevious: false)
        return true
    }
}
