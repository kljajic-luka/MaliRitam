import LittleRhythmCore
import SwiftUI

struct HomeActiveFeedStrip: View {
    let draft: ActiveFeedDraft
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    var allowPulse: Bool = true

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var l10n: L10n { store.l10n }

    var body: some View {
        let monotonic = store.currentMonotonicSample()
        let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)
        let activeSideTitle = draft.activeSide == .right ? l10n.sideRight : l10n.sideLeft
        let otherSide: BreastSide = draft.activeSide == .right ? .left : .right
        let otherSideTitle = otherSide == .right ? l10n.sideRight : l10n.sideLeft
        let resumedMeta = store.activeResumedFeedMeta

        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            headerRow(startedClock: startedClock, activeSideTitle: activeSideTitle)

            if let resumedMeta, resumedMeta.gapSeconds >= 60 {
                ResumedTimerGapToggleChip(meta: resumedMeta, kind: .feed, store: store, palette: palette)
            }

            noticeSection(monotonic: monotonic)

            saveFeedButton

            secondaryActions(
                otherSide: otherSide,
                otherSideTitle: otherSideTitle,
                isResumed: resumedMeta != nil
            )
        }
        .nurseryCard(palette: palette, strokeColor: palette.tintFeedInk)
    }

    @ViewBuilder
    private func headerRow(startedClock: String, activeSideTitle: String) -> some View {
        let readout = LiveFeedStripElapsedReadout(
            draft: draft,
            store: store,
            palette: palette,
            locale: locale,
            activeSideTitle: activeSideTitle
        )

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                activeFeedHeaderMeta(
                    startedClock: startedClock,
                    activeSideTitle: activeSideTitle,
                    isPaused: draft.isPaused
                )
                readout
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                activeFeedHeaderMeta(
                    startedClock: startedClock,
                    activeSideTitle: activeSideTitle,
                    isPaused: draft.isPaused
                )
                Spacer(minLength: NotebookSpacing.xs)
                readout
                    .layoutPriority(1)
            }
        }
    }

    @ViewBuilder
    private func noticeSection(monotonic: MonotonicSample?) -> some View {
        if draft.hasClockRollback(at: now, monotonic: monotonic) {
            HomeTimerNoticeStrip(text: l10n.feedClockRollbackNotice, palette: palette)
        } else if draft.isLongRunning(at: now, monotonic: monotonic) {
            HomeTimerNoticeStrip(text: l10n.feedLongRunningNotice, palette: palette)
        }
    }

    private var saveFeedButton: some View {
        Button {
            Task { _ = await store.stopFeedTimer() }
        } label: {
            Text(l10n.feedSaveNursingAction)
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: NotebookSpacing.actionRowMinHeight
            )
        )
        .disabled(store.isSubmitting)
    }

    @ViewBuilder
    private func secondaryActions(otherSide: BreastSide, otherSideTitle: String, isResumed: Bool) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                pauseFeedButton(isPaused: draft.isPaused)
                discardFeedButton(isResumed: isResumed)
            }
        } else if isResumed {
            VStack(spacing: NotebookSpacing.xs) {
                HStack(spacing: NotebookSpacing.xs) {
                    switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                    pauseFeedButton(isPaused: draft.isPaused)
                }
                discardFeedButton(isResumed: true)
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                pauseFeedButton(isPaused: draft.isPaused)
                discardFeedButton(isResumed: false)
            }
        }
    }

    private func activeFeedHeaderMeta(
        startedClock: String,
        activeSideTitle: String,
        isPaused: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xs) {
                HomeActivePulseDot(color: palette.tintFeedInk, isActive: allowPulse && !isPaused)
                Image(systemName: "drop.fill")
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.tintFeedInk)
                    .accessibilityHidden(true)
                Text(
                    isPaused
                        ? "\(l10n.feedInProgressTitle) · \(l10n.feedPausedBadge)"
                        : l10n.feedInProgressTitle
                )
                .titleRounded(.subheadline, weight: .semibold)
                .foregroundStyle(palette.tintFeedInk)
                if !isPaused {
                    LiveActiveReduceMotionBadge(
                        title: l10n.homeDanasSleepActive,
                        tint: palette.tintFeedInk,
                        palette: palette
                    )
                }
            }

            Text("\(l10n.sleepStartedAtPrefix) \(startedClock) · \(activeSideTitle)")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
        }
    }

    private func switchFeedSideButton(otherSide: BreastSide, otherSideTitle: String) -> some View {
        Button {
            Task { _ = await store.switchFeedTimerSide(to: otherSide) }
        } label: {
            Text("\(l10n.feedSwitchToSidePrefix) \(otherSideTitle)")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)
    }

    private func pauseFeedButton(isPaused: Bool) -> some View {
        Button {
            Task { _ = await store.togglePauseFeedTimer() }
        } label: {
            Label {
                Text(isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
            } icon: {
                Image(systemName: isPaused ? "play.fill" : "pause.fill")
                    .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
            }
            .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: isPaused,
                accent: palette.accent
            )
        )
        .motion(.select, value: isPaused)
        .disabled(store.isSubmitting)
    }

    private func discardFeedButton(isResumed: Bool) -> some View {
        Button {
            Task { await store.discardFeedTimer() }
        } label: {
            Text(isResumed ? l10n.cancelResumeKeepSavedAction : l10n.feedDiscardTimerAction)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.warningAccent)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSubmitting)
    }
}
