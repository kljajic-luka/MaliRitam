import LittleRhythmCore
import SwiftUI

/// Compact live sleep row inside `HomeLiveTimerSurface` (`CALM-UX-003` REQ-1..REQ-5).
struct HomeActiveSleepStrip: View {
    let draft: ActiveSleepDraft
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let isPrimary: Bool
    let isCompactDual: Bool
    /// One timer stands centred and large on the shore.
    let isCentred: Bool
    /// Two timers show their readouts in `HomeOpenTimerPair`; only the side switch and the notices stay here.
    var showsReadout = true
    let useNightTonal: Bool
    let onOpenMore: () -> Void
    let onOpenEditActiveSleep: () -> Void

    private var l10n: L10n { store.l10n }

    var body: some View {
        let monotonic = store.currentMonotonicSample()
        let clockText = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)
        let resumedMeta = store.activeResumedSleepMeta

        VStack(alignment: .leading, spacing: isCompactDual ? NotebookSpacing.xs : NotebookSpacing.sm) {
            if showsReadout { heroHeaderRow(clockText: clockText) }

            Group {
                if let resumedMeta, resumedMeta.gapSeconds >= 60 {
                    ResumedTimerGapToggleChip(meta: resumedMeta, kind: .sleep, store: store, palette: palette)
                }
                noticeSection(monotonic: monotonic)
            }
            .padding(.vertical, showsReadout ? 0 : NotebookSpacing.xs)

            // With two timers the pads alone stop them and `•••` sits beside the readout (`FD #32` Q4).
            if !isCompactDual { actionRow }
        }
        .accessibilityElement(children: .contain)
        .sleepTimerActions(store: store, isOn: showsReadout, onOpenEditActiveSleep: onOpenEditActiveSleep)
    }

    private var sleepTitleText: String {
        if let firstTag = draft.tags.first {
            return "\(l10n.homeHeroSleepingTitle) · \(l10n.sleepTagTitle(firstTag))"
        }
        return l10n.homeHeroSleepingTitle
    }

    @ViewBuilder
    private func heroHeaderRow(clockText: String) -> some View {
        let density: HomeLiveTimerDensity = isCompactDual ? .compactDual : .standard
        let digitStyle = HomeLiveTimerOrdering.digitScale(isPrimary: isPrimary, density: density).textStyle
        let edge: HorizontalAlignment = isCentred ? .center : .leading
        let readout = VStack(alignment: edge, spacing: isCompactDual ? 2 : NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xs) {
                Circle().fill(palette.tintSleepInk).frame(width: 7, height: 7).accessibilityHidden(true)
                Text(sleepTitleText)
                    .titleRounded(.subheadline, weight: .semibold).foregroundStyle(palette.sceneLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
            LiveSleepElapsedText(
                draft: draft, store: store, palette: palette, locale: locale,
                textStyle: digitStyle, digits: isCentred ? 50 : nil, onScene: true
            )
            Text("\(l10n.liveTimerSincePrefix) \(clockText)")
                .font(.subheadline).monospacedDigit().foregroundStyle(palette.sceneLabel)
        }
        .multilineTextAlignment(isCentred ? .center : .leading)
        .frame(maxWidth: .infinity, alignment: Alignment(horizontal: edge, vertical: .center))

        if isCompactDual {
            HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                readout
                HomeLiveMoreButton(
                    label: l10n.liveTimerMoreOptionsLabel, palette: palette,
                    minSize: NotebookSpacing.minHitTarget, action: onOpenMore
                )
                .accessibilityIdentifier("home.timer.sleep.more")
            }
        } else {
            readout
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

    private var actionRow: some View {
        let buttonHeight: CGFloat = isCompactDual ? NotebookSpacing.minHitTarget : 48
        return HStack(spacing: NotebookSpacing.xs) {
            Button {
                Task { _ = await store.stopSleep() }
            } label: {
                Text(l10n.homeSleepPadStopAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle.liveTimerAction(
                    palette: palette, kind: .sleep, isTonal: useNightTonal, minHeight: buttonHeight)
            )
            .disabled(store.isSubmitting)
            .accessibilityIdentifier("home.timer.sleep.stop")

            HomeLiveMoreButton(
                label: l10n.liveTimerMoreOptionsLabel,
                palette: palette,
                minSize: buttonHeight,
                action: onOpenMore
            )
            .accessibilityIdentifier("home.timer.sleep.more")
        }
    }
}

extension View {
    /// The VoiceOver actions of a running sleep. With two timers the strip can be empty, so they move to `•••`.
    func sleepTimerActions(store: AppStore, isOn: Bool, onOpenEditActiveSleep: @escaping () -> Void) -> some View {
        accessibilityActions {
            if isOn {
                Button(store.l10n.sleepAdjustStartTimeFullAction, action: onOpenEditActiveSleep)
                Button(
                    store.activeResumedSleepMeta != nil
                        ? store.l10n.cancelResumeKeepSavedAction : store.l10n.sleepDiscardTimerAction
                ) {
                    Task { await store.discardSleep() }
                }
            }
        }
    }
}

/// Shared `•••` button for Home's live timer rows (`48 × 48 pt` standard, `44 × 44 pt` compact dual; `CALM-UX-003` REQ-2).
struct HomeLiveMoreButton: View {
    let label: String
    let palette: NurseryPalette
    var minSize: CGFloat = 48
    let action: () -> Void

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        let fill = palette.resolvedTheme == .night ? palette.surface : palette.background
        Button(action: action) {
            Image(systemName: "ellipsis")
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .frame(minWidth: minSize, minHeight: minSize)
                .background(shape.fill(fill))
                .overlay(
                    shape.strokeBorder(palette.border.opacity(0.65), lineWidth: 1 / max(displayScale, 1))
                )
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(label)
    }
}

/// 1-tap inline gap inclusion toggle for resumed timers (`gapSeconds >= 60`).
struct ResumedTimerGapToggleChip: View {
    let meta: ResumedTimerSessionMeta
    let kind: ResumedTimerKind
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let gapMinutes = max(1, Int((Double(meta.gapSeconds) / 60.0).rounded()))
        let label =
            meta.includeGap
            ? store.l10n.resumedTimerIncludeGapLabel(minutes: gapMinutes)
            : store.l10n.resumedTimerSkipGapLabel(minutes: gapMinutes)

        Button {
            Task { _ = await store.toggleResumedTimerGap(kind: kind, includeGap: !meta.includeGap) }
        } label: {
            Label(label, systemImage: meta.includeGap ? "clock.badge.checkmark" : "clock")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: meta.includeGap,
                accent: palette.accent
            )
        )
        .motion(.select, value: meta.includeGap)
        .disabled(store.isSubmitting)
        .accessibilityAddTraits(meta.includeGap ? .isSelected : [])
        .accessibilityIdentifier("timer.resumed.gapToggle.\(kind.rawValue)")
    }
}

/// Calm ADR-024 `timerActive` indicator (`opacity 1.0 <-> 0.75` over `2.4 s`, static under Reduce Motion).
/// Retained for `FeedNursingTimerSection` inside the capture sheet.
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
                .fill(palette.surface)
        )
    }
}
