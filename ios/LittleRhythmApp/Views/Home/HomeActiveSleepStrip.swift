import LittleRhythmCore
import SwiftUI

struct HomeActiveSleepStrip: View {
    let draft: ActiveSleepDraft
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    var allowPulse: Bool = true
    let onOpenEditActiveSleep: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var l10n: L10n { store.l10n }
    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        let monotonic = store.currentMonotonicSample()
        let elapsed = draft.elapsedSeconds(at: now, monotonic: monotonic)
        let elapsedText = formatHMS(elapsed)
        let clockText = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)
        let spokenDuration = SerbianFormatter.formatDuration(
            seconds: elapsed,
            locale: locale
        )

        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            headerRow(
                clockText: clockText,
                elapsedText: elapsedText,
                spokenDuration: spokenDuration
            )

            sleepTagsGrid

            noticeSection(monotonic: monotonic)

            stopSleepButton

            secondaryActions
        }
        .nurseryCard(palette: palette, strokeColor: palette.tintSleepInk)
    }

    @ViewBuilder
    private func headerRow(
        clockText: String,
        elapsedText: String,
        spokenDuration: String
    ) -> some View {
        let readout = Text(elapsedText)
            .heroNumber(.title2, weight: .bold)
            .foregroundStyle(palette.primaryText)
            .contentTransition(allowsNumericTransition ? .numericText() : .identity)
            .motion(.number, value: elapsedText)
            .accessibilityValue(spokenDuration)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                activeSleepHeaderMeta(clockText: clockText)
                readout
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                activeSleepHeaderMeta(clockText: clockText)
                Spacer(minLength: NotebookSpacing.xs)
                readout
            }
        }
    }

    private var sleepTagsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 108), spacing: NotebookSpacing.xs)],
            alignment: .leading,
            spacing: NotebookSpacing.xs
        ) {
            ForEach(SleepTag.allCases, id: \.self) { tag in
                let isSelected = draft.tags.contains(tag)
                Button {
                    var nextTags = draft.tags
                    if isSelected {
                        nextTags.removeAll { $0 == tag }
                    } else {
                        nextTags.append(tag)
                    }
                    Task {
                        _ = await store.updateActiveSleep(startedAtUtc: draft.startedAtUtc, tags: nextTags)
                    }
                } label: {
                    Text(l10n.sleepTagTitle(tag))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: isSelected,
                        accent: palette.accent
                    )
                )
                .disabled(store.isSubmitting)
            }
        }
    }

    @ViewBuilder
    private func noticeSection(monotonic: MonotonicSample?) -> some View {
        if draft.hasClockRollback(at: now, monotonic: monotonic) {
            HomeTimerNoticeStrip(text: l10n.sleepClockRollbackNotice, palette: palette)
        } else if draft.isLongRunning(at: now, monotonic: monotonic) {
            HomeTimerNoticeStrip(text: l10n.sleepLongRunningNotice, palette: palette)
        }
    }

    private var stopSleepButton: some View {
        Button {
            Task { _ = await store.stopSleep() }
        } label: {
            Text(l10n.sleepStopAction)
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
    private var secondaryActions: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                adjustTimerButton
                discardTimerButton
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                adjustTimerButton
                discardTimerButton
            }
        }
    }

    private func activeSleepHeaderMeta(clockText: String) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xs) {
                HomeActivePulseDot(color: palette.tintSleepInk, isActive: allowPulse)
                Image(systemName: "moon.stars.fill")
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.tintSleepInk)
                    .accessibilityHidden(true)
                Text(l10n.sleepInProgressTitle)
                    .titleRounded(.subheadline, weight: .semibold)
                    .foregroundStyle(palette.tintSleepInk)
            }

            Text("\(l10n.sleepStartedAtPrefix) \(clockText)")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
        }
    }

    private var adjustTimerButton: some View {
        Button {
            onOpenEditActiveSleep()
        } label: {
            Text(l10n.sleepAdjustStartAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    private var discardTimerButton: some View {
        Button {
            Task { await store.discardSleep() }
        } label: {
            Text(l10n.sleepDiscardTimerAction)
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

    private func formatHMS(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let remainingSeconds = total % 60
        return String(format: "%02d:%02d:%02d", hours, minutes, remainingSeconds)
    }
}

/// Calm ADR-024 `timerActive` indicator (`opacity 1.0 <-> 0.75` over `2.4 s`, static under Reduce Motion).
struct HomeActivePulseDot: View {
    let color: Color
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    var body: some View {
        let resolved = MotionResolver.resolve(.timerActive, reduceMotion: reduceMotion, clock: clock)
        Group {
            if isActive && !reduceMotion {
                Circle()
                    .fill(color)
                    .phaseAnimator([false, true]) { content, dimmed in
                        content.opacity(dimmed ? resolved.timerActiveMinOpacity : 1.0)
                    } animation: { _ in
                        resolved.animation
                    }
            } else {
                Circle()
                    .fill(color)
            }
        }
        .frame(width: 8, height: 8)
        .accessibilityHidden(true)
    }
}

struct HomeTimerNoticeStrip: View {
    let text: String
    let palette: NurseryPalette

    var body: some View {
        HStack(alignment: .top, spacing: NotebookSpacing.xs) {
            Image(systemName: "clock.badge.exclamationmark")
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(palette.warningAccent)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
    }
}
