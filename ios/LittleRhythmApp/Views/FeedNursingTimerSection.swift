import LittleRhythmCore
import SwiftUI

struct FeedNursingTimerSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var timerStartOffset: FeedTimerStartOffset = .now
    @State private var timerNoteText = ""

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var offsetGridColumns: [GridItem] {
        if dynamicTypeSize.isAccessibilitySize {
            return [GridItem(.flexible())]
        }
        return [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)]
    }

    var body: some View {
        if let draft = store.home.activeFeed {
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
        let summaryText =
            "\(l10n.sleepStartedAtPrefix) \(startedClock) · "
            + "\(l10n.feedTotalLabel): \(formatMinutesSeconds(totalSeconds))"
        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(titleText)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)

            Text(summaryText)
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityValue(spokenTotal)
        }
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
            .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(palette.elevatedSurface))
    }

    private var saveNursingButton: some View {
        Button {
            Task {
                let cleanNote = sanitizeCaptureNote(timerNoteText)
                let didStop = await store.stopFeedTimer(note: cleanNote)
                if didStop { dismiss() }
            }
        } label: {
            Text(l10n.feedSaveNursingAction)
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: 52
            )
        )
        .disabled(store.isSubmitting)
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
        Button {
            Task {
                await store.discardFeedTimer()
                dismiss()
            }
        } label: {
            Text(l10n.feedDiscardTimerAction)
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: NotebookSpacing.minHitTarget,
                foregroundColor: palette.warningAccent
            )
        )
        .disabled(store.isSubmitting)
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
