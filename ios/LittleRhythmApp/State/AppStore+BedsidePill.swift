import Foundation
import LittleRhythmCore

extension UndoBannerState {
    /// What the pill names; `nil` keeps today's general text (deletes, care, entries without a detail).
    var summary: BedsidePillSummary? {
        switch self {
        case .created(let event): return BedsidePillSummary(savedEvent: event)
        case .sleepTimerStarted(let draft): return BedsidePillSummary(startedSleep: draft)
        case .feedTimerStarted(let draft): return BedsidePillSummary(startedFeed: draft)
        case .editSaved: return .editSaved
        case .deleted, .careCreated, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded: return nil
        }
    }

    var isTimerStart: Bool {
        switch self {
        case .sleepTimerStarted, .feedTimerStarted: return true
        default: return false
        }
    }

    var offersUndo: Bool {
        if case .editSaved = self { return false }
        return true
    }

    var offersEdit: Bool {
        if case .created = self { return true }
        return isTimerStart
    }

    /// A check for something kept, the undo arrow for something removed.
    var glyphName: String {
        switch self {
        case .created, .careCreated, .sleepTimerStarted, .feedTimerStarted, .editSaved: return "checkmark.circle.fill"
        case .deleted, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded:
            return "arrow.uturn.backward.circle.fill"
        }
    }

    /// `×2` shows only beside general texts. The count itself still covers every log in the run, named ones included.
    var allowsCoalescedCount: Bool {
        if case .created(let event) = self, event.kind == .feed { return false }
        return summary == nil
    }
}

/// Store side of the pill (`ADR-042` decision 4, bedside spec §5): the exact Undo, the timer-start pill and
/// the confirmation after an edit.
extension AppStore {
    /// Poništi acts only while the pill still stands for `banner`, never on a newer result behind it.
    func performUndo(of banner: UndoBannerState) async {
        guard undoBanner == banner else { return }
        await performUndo()
    }

    /// Discards the timer that was just started, silently (no `Vrati` pill), and no other timer.
    func undoTimerStart(_ banner: UndoBannerState, wasRapidUndo: Bool) async throws {
        let isDiscarded: Bool
        switch banner {
        case .sleepTimerStarted(let draft): isDiscarded = try await service.undoSleepStart(draftId: draft.id)
        case .feedTimerStarted(let draft): isDiscarded = try await service.undoFeedStart(draftId: draft.id)
        default: return
        }
        if isDiscarded {
            haptics.playUndoRewind(enabled: preferences.hapticsEnabled)
            postAccessibilityAnnouncement(l10n.undoTimerDiscardedBannerText)
            if wasRapidUndo { await recordUXFriction(.rapidUndo) }
        }
        await reloadAll()
        if homeDanasSummary.isEmpty { cancelPendingFirstLogSettle() }
    }

    /// `Izmena je sačuvana`, with no buttons: a correction is never undone from the pill.
    func confirmEditSaved(id: UUID) {
        showUndoBanner(.editSaved(id))
        announceUndoBanner(.editSaved(id))
    }

    /// A side changed on the timer that was just started is a correction, so the pill stops offering an Undo for it.
    /// Behind an open sheet the confirmation waits until the sheet closes.
    func confirmStartCorrected(_ draft: ActiveFeedDraft) {
        guard case .feedTimerStarted(let started) = undoBanner, started.id == draft.id,
            started.activeSide != draft.activeSide
        else { return }
        let isBehindSheet = undoToastState?.isPaused == true
        confirmEditSaved(id: draft.id)
        if isBehindSheet { pauseUndoTimer() }
    }

    /// The running timers as start pills, to notice when one ends, is replaced or changes.
    var runningTimerPills: [UndoBannerState?] {
        [
            home.activeSleep.map(UndoBannerState.sleepTimerStarted),
            home.activeFeed.map(UndoBannerState.feedTimerStarted),
        ]
    }

    /// A start pill whose timer has ended, been replaced or no longer matches its text has nothing left to undo.
    func closeTimerStartPillIfStale() {
        guard let banner = undoBanner, banner.isTimerStart else { return }
        let isStillTrue = runningTimerPills.contains { running in
            guard let running, running.id == banner.id else { return false }
            return pillText(running) == pillText(banner)
        }
        if !isStillTrue { dismissUndoBanner() }
    }

    /// The pill pauses while the app is away, so a start pill must not wait there: hours later its Poništi
    /// would silently wipe a long sleep or feed.
    func closeTimerStartPill() {
        if undoBanner?.isTimerStart == true { dismissUndoBanner() }
    }

    /// A start pill can wait behind its sheet, but it is gone a minute after the start wherever it is, so not even
    /// a tap while the sheet slides away can wipe a long feed or sleep.
    func closeStartPillAfterItsMinute(_ banner: UndoBannerState) {
        guard banner.isTimerStart else { return }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(BedsideMoment.startPillLifeSeconds))
            if self?.undoBanner == banner { self?.dismissUndoBanner() }
        }
    }

    private func pillText(_ banner: UndoBannerState) -> String {
        l10n.spokenUndoBannerTitle(for: banner, volumeUnit: babyProfile.volumeUnit, timeZone: currentTimeZone)
    }

    func announceUndoBanner(_ banner: UndoBannerState) {
        let spoken = pillText(banner)
        // A named entry is heard as saved first: "Sačuvano. Pelena, mokra".
        let isSavedEntry = banner.summary?.undoScope == .deleteEntry
        postAccessibilityAnnouncement(
            isSavedEntry ? "\(l10n.undoCreatedBannerText). \(spoken)" : spoken, delayMilliseconds: 150)
    }
}
