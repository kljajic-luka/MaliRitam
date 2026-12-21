import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - The pill (`ADR-042` decision 4, bedside spec §5)

    /// The exact saved or started result, or today's general text when the entry has no detail to name.
    public func undoBannerTitle(for state: UndoBannerState, volumeUnit: VolumeUnit, timeZone: TimeZone) -> String {
        if let summary = state.summary {
            return SerbianFormatter.formatBedsidePill(
                summary, volumeUnit: volumeUnit, timeZone: timeZone, locale: locale)
        }
        return generalUndoBannerTitle(for: state)
    }

    /// The same facts for VoiceOver, without the separator dot.
    public func spokenUndoBannerTitle(
        for state: UndoBannerState, volumeUnit: VolumeUnit, timeZone: TimeZone
    ) -> String {
        if let summary = state.summary {
            return SerbianFormatter.spokenBedsidePill(
                summary, volumeUnit: volumeUnit, timeZone: timeZone, locale: locale)
        }
        return generalUndoBannerTitle(for: state)
    }

    public func undoBannerActionTitle(for state: UndoBannerState) -> String {
        switch state {
        case .created, .careCreated, .sleepTimerStarted, .feedTimerStarted, .editSaved:
            return undoCreatedAction
        case .deleted, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded:
            return undoDeletedAction
        }
    }

    private func generalUndoBannerTitle(for state: UndoBannerState) -> String {
        switch state {
        case .created(let event):
            return event.kind == .feed ? undoFeedCreatedBannerText : undoCreatedBannerText
        case .careCreated, .sleepTimerStarted, .feedTimerStarted, .editSaved:
            return undoCreatedBannerText
        case .deleted:
            return undoDeletedBannerText
        case .careDeleted:
            return careDeletedBannerText
        case .sleepTimerDiscarded, .feedTimerDiscarded:
            return undoTimerDiscardedBannerText
        }
    }

    // MARK: - Night link state (bedside spec §3; proofreader flags `home.night.expanded` and `home.night.collapsed`)

    /// VoiceOver value of `Prikaži sve` / `Sakrij`.
    public func homeNightLinkValue(isRevealed: Bool) -> String {
        isRevealed ? pick("Prošireno", "Expanded") : pick("Skupljeno", "Collapsed")
    }
}
