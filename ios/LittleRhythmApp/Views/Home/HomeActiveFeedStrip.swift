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
    @Environment(\.motionClock) private var clock

    private var l10n: L10n { store.l10n }
    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        let monotonic = store.currentMonotonicSample()
        let counts = draft.elapsedSeconds(at: now, monotonic: monotonic)
        let activeSeconds = draft.activeSide == .right ? counts.right : counts.left
        let activeClockText = formatMS(activeSeconds)
        let totalClockText = formatMS(counts.total)
        let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)
        let activeSideTitle = draft.activeSide == .right ? l10n.sideRight : l10n.sideLeft
        let otherSide: BreastSide = draft.activeSide == .right ? .left : .right
        let otherSideTitle = otherSide == .right ? l10n.sideRight : l10n.sideLeft
        let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            headerRow(
                startedClock: startedClock,
                activeSideTitle: activeSideTitle,
                activeClockText: activeClockText,
                totalClockText: totalClockText,
                spokenTotal: spokenTotal
            )

            noticeSection(monotonic: monotonic)

            saveFeedButton

            secondaryActions(otherSide: otherSide, otherSideTitle: otherSideTitle)
        }
        .nurseryCard(palette: palette, strokeColor: palette.tintFeedInk)
    }

    @ViewBuilder
    private func headerRow(
        startedClock: String,
        activeSideTitle: String,
        activeClockText: String,
        totalClockText: String,
        spokenTotal: String
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                activeFeedHeaderMeta(
                    startedClock: startedClock,
                    activeSideTitle: activeSideTitle,
                    isPaused: draft.isPaused
                )
                activeFeedTimerReadout(
                    activeSideTitle: activeSideTitle,
                    activeClockText: activeClockText,
                    totalClockText: totalClockText,
                    spokenTotal: spokenTotal
                )
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                activeFeedHeaderMeta(
                    startedClock: startedClock,
                    activeSideTitle: activeSideTitle,
                    isPaused: draft.isPaused
                )
                Spacer(minLength: NotebookSpacing.xs)
                activeFeedTimerReadout(
                    activeSideTitle: activeSideTitle,
                    activeClockText: activeClockText,
                    totalClockText: totalClockText,
                    spokenTotal: spokenTotal
                )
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
    private func secondaryActions(otherSide: BreastSide, otherSideTitle: String) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                pauseFeedButton(isPaused: draft.isPaused)
                discardFeedButton
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                pauseFeedButton(isPaused: draft.isPaused)
                discardFeedButton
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
            }

            Text("\(l10n.sleepStartedAtPrefix) \(startedClock) · \(activeSideTitle)")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
        }
    }

    private func activeFeedTimerReadout(
        activeSideTitle: String,
        activeClockText: String,
        totalClockText: String,
        spokenTotal: String
    ) -> some View {
        VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: NotebookSpacing.xxs) {
            Text("\(activeSideTitle): \(activeClockText)")
                .number(.title3, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: activeClockText)
            Text("\(l10n.feedTotalLabel): \(totalClockText)")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: totalClockText)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(activeSideTitle): \(activeClockText), \(l10n.feedTotalLabel): \(totalClockText)")
        .accessibilityValue(spokenTotal)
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
            Text(isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: isPaused,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)
    }

    private var discardFeedButton: some View {
        Button {
            Task { await store.discardFeedTimer() }
        } label: {
            Text(l10n.feedDiscardTimerAction)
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

    private func formatMS(_ seconds: Int) -> String {
        let total = max(0, seconds)
        let minutes = total / 60
        let remainingSeconds = total % 60
        return String(format: "%02d:%02d", minutes, remainingSeconds)
    }
}
