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

    /// `×2` only beside general texts: a named result, or a feed, always stands for one entry.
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

    /// A start pill whose timer has ended or been replaced has nothing left to undo.
    func closeTimerStartPillIfEnded() {
        switch undoBanner {
        case .sleepTimerStarted(let draft) where home.activeSleep?.id != draft.id: dismissUndoBanner()
        case .feedTimerStarted(let draft) where home.activeFeed?.id != draft.id: dismissUndoBanner()
        default: break
        }
    }

    /// The pill pauses while the app is away, so a start pill must not wait there: hours later its Poništi
    /// would silently wipe a long sleep or feed.
    func closeTimerStartPill() {
        if undoBanner?.isTimerStart == true { dismissUndoBanner() }
    }

    func announceUndoBanner(_ banner: UndoBannerState) {
        let spoken = l10n.spokenUndoBannerTitle(
            for: banner, volumeUnit: babyProfile.volumeUnit, timeZone: currentTimeZone)
        // A named entry is heard as saved first: "Sačuvano. Pelena, mokra".
        let isSavedEntry = banner.summary?.undoScope == .deleteEntry
        postAccessibilityAnnouncement(
            isSavedEntry ? "\(l10n.undoCreatedBannerText). \(spoken)" : spoken, delayMilliseconds: 150)
    }
}
