import LittleRhythmCore
import SwiftUI

/// Compact live nursing row inside `HomeLiveTimerSurface` (`CALM-UX-003` REQ-1..REQ-5).
struct HomeActiveFeedStrip: View {
    let draft: ActiveFeedDraft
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

    @Environment(\.displayScale) private var displayScale

    private var l10n: L10n { store.l10n }

    var body: some View {
        let monotonic = store.currentMonotonicSample()
        let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)
        let resumedMeta = store.activeResumedFeedMeta
        let isResumed = resumedMeta != nil

        VStack(alignment: .leading, spacing: isCompactDual ? NotebookSpacing.xs : NotebookSpacing.sm) {
            if showsReadout { heroHeaderRow(startedClock: startedClock) }

            sideSegmentedToggle

            if let resumedMeta, resumedMeta.gapSeconds >= 60 {
                ResumedTimerGapToggleChip(meta: resumedMeta, kind: .feed, store: store, palette: palette)
            }

            noticeSection(monotonic: monotonic)

            // With two timers the pads alone stop them and `•••` sits beside the readout (`FD #32` Q4).
            if !isCompactDual { actionRow }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAction(
            named: Text(draft.isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
        ) {
            Task { _ = await store.togglePauseFeedTimer() }
        }
        .accessibilityAction(
            named: Text(isResumed ? l10n.cancelResumeKeepSavedAction : l10n.feedDiscardTimerAction)
        ) {
            Task { await store.discardFeedTimer() }
        }
    }

    @ViewBuilder
    private func heroHeaderRow(startedClock: String) -> some View {
        let density: HomeLiveTimerDensity = isCompactDual ? .compactDual : .standard
        let digitStyle = HomeLiveTimerOrdering.digitScale(isPrimary: isPrimary, density: density).textStyle
        let title =
            draft.isPaused
            ? "\(l10n.liveTimerNursingTitle) · \(l10n.feedPausedBadge)"
            : l10n.liveTimerNursingTitle
        let edge: HorizontalAlignment = isCentred ? .center : .leading
        let readout = VStack(alignment: edge, spacing: isCompactDual ? 2 : NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xs) {
                Circle().fill(palette.tintFeedInk).frame(width: 7, height: 7).accessibilityHidden(true)
                Text(title).titleRounded(.subheadline, weight: .semibold).foregroundStyle(palette.sceneLabel)
                    .fixedSize(horizontal: false, vertical: true)
            }
            LiveFeedActiveSideElapsedText(
                draft: draft, store: store, palette: palette, locale: locale,
                textStyle: digitStyle, digits: isCentred ? 50 : nil, onScene: true
            )
            LiveFeedTrailingMetaText(draft: draft, store: store, palette: palette, startedClock: startedClock)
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
                .accessibilityIdentifier("home.timer.feed.more")
            }
        } else {
            readout
        }
    }

    private var sideSegmentedToggle: some View {
        let containerShape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        let trackFill = palette.resolvedTheme == .night ? palette.surface : palette.background
        return HStack(spacing: 2) {
            sideSegmentButton(side: .left, title: l10n.sideLeft, identifier: "home.timer.feed.side.left")
                .frame(maxWidth: .infinity)
            sideSegmentButton(side: .right, title: l10n.sideRight, identifier: "home.timer.feed.side.right")
                .frame(maxWidth: .infinity)
        }
        .padding(isCompactDual ? 2 : 3)
        .background(containerShape.fill(trackFill))
        .overlay(
            containerShape.strokeBorder(palette.border.opacity(0.65), lineWidth: 1 / max(displayScale, 1))
        )
        .motion(.select, value: draft.activeSide)
    }

    private func sideSegmentButton(side: BreastSide, title: String, identifier: String) -> some View {
        let isSelected = draft.activeSide == side
        let segmentShape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius - 2, style: .continuous)
        let activeFill = palette.resolvedTheme == .night ? palette.background : palette.surface
        return Button {
            guard !isSelected else { return }
            Task { _ = await store.switchFeedTimerSide(to: side) }
        } label: {
            Text(title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? palette.primaryText : palette.secondaryText)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .background(
                    segmentShape.fill(isSelected ? activeFill : Color.clear)
                )
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSubmitting)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder
    private func noticeSection(monotonic: MonotonicSample?) -> some View {
        if draft.hasClockRollback(at: now, monotonic: monotonic) {
            HomeTimerNoticeStrip(text: l10n.feedClockRollbackNotice, palette: palette)
        } else if draft.isLongRunning(at: now, monotonic: monotonic) {
            HomeTimerNoticeStrip(text: l10n.feedLongRunningNotice, palette: palette)
        }
    }

    private var actionRow: some View {
        let buttonHeight: CGFloat = isCompactDual ? NotebookSpacing.minHitTarget : 48
        return HStack(spacing: NotebookSpacing.xs) {
            Button {
                Task { _ = await store.stopFeedTimer() }
            } label: {
                Text(l10n.feedSaveNursingAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle.liveTimerAction(
                    palette: palette, kind: .feed, isTonal: useNightTonal, minHeight: buttonHeight)
            )
            .disabled(store.isSubmitting)
            .accessibilityIdentifier("home.timer.feed.save")

            HomeLiveMoreButton(
                label: l10n.liveTimerMoreOptionsLabel,
                palette: palette,
                minSize: buttonHeight,
                action: onOpenMore
            )
            .accessibilityIdentifier("home.timer.feed.more")
        }
    }
}
