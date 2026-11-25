import LittleRhythmCore
import SwiftUI

struct FeedNursingTimerSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var timerStartOffset: FeedTimerStartOffset = .now
    @State private var timerNoteText = ""
    @State private var discardHapticCount = 0
    @State private var finishingDraft: ActiveFeedDraft?

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    private var offsetGridColumns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)]
    }

    var body: some View {
        if let draft = store.home.activeFeed ?? finishingDraft {
            activeTimerView(draft: draft)
        } else {
            idleTimerView
        }
    }

    // MARK: - Active Timer

    private func activeTimerView(draft: ActiveFeedDraft) -> some View {
        TimelineView(.periodic(from: .now, by: draft.isPaused ? 20.0 : 1.0)) { context in
            let now = context.date
            let monotonic = store.currentMonotonicSample()
            let counts = draft.elapsedSeconds(at: now, monotonic: monotonic)
            let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: store.currentTimeZone)
            let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                activeTimerHeader(
                    draft: draft,
                    startedClock: startedClock,
                    totalSeconds: counts.total,
                    spokenTotal: spokenTotal
                )

                activeTimerNotice(draft: draft, now: now, monotonic: monotonic)

                FeedActiveSideButtons(
                    store: store,
                    draft: draft,
                    leftSeconds: counts.left,
                    rightSeconds: counts.right,
                    palette: palette
                )

                saveNursingButton
                pauseResumeButton(isPaused: draft.isPaused)
                CaptureNoteInputSection(title: l10n.noteOptionalTitle, text: $timerNoteText, palette: palette)
                discardTimerButton
            }
        }
    }

    private func activeTimerHeader(
        draft: ActiveFeedDraft,
        startedClock: String,
        totalSeconds: Int,
        spokenTotal: String
    ) -> some View {
        let titleText =
            draft.isPaused
            ? "\(l10n.feedInProgressTitle) · \(l10n.feedPausedBadge)"
            : l10n.feedInProgressTitle
        let formattedTotal = formatMinutesSeconds(totalSeconds)

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack(spacing: NotebookSpacing.xs) {
                HomeActivePulseDot(color: palette.tintFeedInk, isActive: !draft.isPaused)
                Image(systemName: "drop.fill")
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(palette.tintFeedInk)
                    .accessibilityHidden(true)
                Text(titleText)
                    .titleRounded(.subheadline, weight: .semibold)
                    .foregroundStyle(palette.tintFeedInk)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(formattedTotal)
                .heroNumber(.largeTitle, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: formattedTotal)

            Text("\(l10n.sleepStartedAtPrefix) \(startedClock) · \(l10n.feedTotalLabel)")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette, strokeColor: palette.tintFeedInk)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(titleText), \(l10n.sleepStartedAtPrefix) \(startedClock)")
        .accessibilityValue(spokenTotal)
    }

    @ViewBuilder
    private func activeTimerNotice(
        draft: ActiveFeedDraft,
        now: Date,
        monotonic: MonotonicSample?
    ) -> some View {
        if draft.hasClockRollback(at: now, monotonic: monotonic) {
            warningNoticeBanner(l10n.feedClockRollbackNotice)
        } else if draft.isLongRunning(at: now, monotonic: monotonic) {
            warningNoticeBanner(l10n.feedLongRunningNotice)
        }
    }

    private func warningNoticeBanner(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(palette.warningAccent)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
            .padding(NotebookSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .fill(palette.elevatedSurface)
            )
    }

    private var saveNursingButton: some View {
        SaveMomentButton(
            title: l10n.feedSaveNursingAction,
            palette: palette,
            isDisabled: store.isSubmitting || finishingDraft != nil,
            onCommit: {
                finishingDraft = store.home.activeFeed
                let cleanNote = sanitizeCaptureNote(timerNoteText)
                let didStop = await store.stopFeedTimer(note: cleanNote)
                if !didStop { finishingDraft = nil }
                return didStop
            },
            onCommittedDismiss: { dismiss() }
        )
        .accessibilityIdentifier("feed.sheet.saveNursing")
    }

    private func pauseResumeButton(isPaused: Bool) -> some View {
        Button {
            Task { _ = await store.togglePauseFeedTimer() }
        } label: {
            Text(isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: NotebookSpacing.minHitTarget
            )
        )
        .disabled(store.isSubmitting)
    }

    private var discardTimerButton: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button(role: .destructive) {
            discardHapticCount += 1
            Task {
                await store.discardFeedTimer()
                dismiss()
            }
        } label: {
            Text(l10n.feedDiscardTimerAction)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.warningAccent)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.xs)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .background(shape.fill(palette.elevatedSurface))
                .overlay(shape.stroke(palette.border, lineWidth: 1))
                .contentShape(shape)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(store.isSubmitting)
        .haptic(.destructiveConfirm, trigger: discardHapticCount)
    }

    // MARK: - Idle Timer

    private var idleTimerView: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            CaptureSectionLabel(text: l10n.timeSectionTitle, palette: palette)

            LazyVGrid(columns: offsetGridColumns, alignment: .leading, spacing: NotebookSpacing.xs) {
                ForEach(FeedTimerStartOffset.allCases) { option in
                    Button(option.title(l10n)) {
                        timerStartOffset = option
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: timerStartOffset == option,
                            accent: palette.accent
                        )
                    )
                }
            }
            .haptic(.selection, trigger: timerStartOffset)
            .motion(.select, value: timerStartOffset)

            startSideButtons
        }
    }

    @ViewBuilder
    private var startSideButtons: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.sm) {
                startButton(.left, title: l10n.feedLeftSideButton)
                startButton(.right, title: l10n.feedRightSideButton)
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                startButton(.left, title: l10n.feedLeftSideButton)
                startButton(.right, title: l10n.feedRightSideButton)
            }
        }
    }

    private func startButton(_ side: BreastSide, title: String) -> some View {
        FeedStartSideButton(
            store: store,
            side: side,
            title: title,
            startOffset: timerStartOffset,
            palette: palette
        )
    }
}
