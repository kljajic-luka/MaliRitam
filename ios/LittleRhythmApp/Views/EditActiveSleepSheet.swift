import LittleRhythmCore
import SwiftUI

/// Sheet for adjusting start time, tagging, stopping, or discarding an active sleep timer.
public struct EditActiveSleepSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var activeStartEdit: Date
    @State private var activeTags: [SleepTag]
    @State private var stopNote = ""
    @State private var discardHapticCount = 0
    @State private var finishingDraft: ActiveSleepDraft?
    @State private var isFinishingSave = false

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._activeStartEdit = State(initialValue: store.home.activeSleep?.startedAtUtc ?? store.currentNow)
        self._activeTags = State(initialValue: store.home.activeSleep?.tags ?? [])
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        CaptureSheetScaffold(store: store, palette: palette, title: l10n.sleepEditActiveTitle) {
            if let draft = store.home.activeSleep ?? finishingDraft {
                activeTimerHeader(draft: draft)
            }

            stopSleepButton

            NotebookHairlineDivider(palette: palette)

            startTimeCard

            SleepTagSelector(
                selectedTags: $activeTags,
                palette: palette,
                l10n: l10n
            )

            updateStartButton

            CaptureNoteInputSection(title: l10n.noteOptionalTitle, text: $stopNote, palette: palette)

            discardSleepButton
        }
    }

    private func activeTimerHeader(draft: ActiveSleepDraft) -> some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { context in
            let monotonic = store.currentMonotonicSample()
            let elapsed = draft.elapsedSeconds(at: context.date, monotonic: monotonic)
            let elapsedText = formatHoursMinutesSeconds(elapsed)
            let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: store.currentTimeZone)
            let spokenDuration = SerbianFormatter.formatDuration(seconds: elapsed, locale: locale)

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack(spacing: NotebookSpacing.xs) {
                    HomeActivePulseDot(color: palette.tintSleepInk, isActive: true)
                    Image(systemName: "moon.stars.fill")
                        .font(.subheadline.weight(.semibold))
                        .symbolRenderingMode(.hierarchical)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(palette.tintSleepInk)
                        .accessibilityHidden(true)
                    Text(l10n.sleepInProgressTitle)
                        .titleRounded(.subheadline, weight: .semibold)
                        .foregroundStyle(palette.tintSleepInk)
                        .multilineTextAlignment(.leading)
                        .lineLimit(nil)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text(elapsedText)
                    .heroNumber(.largeTitle, weight: .bold)
                    .foregroundStyle(palette.primaryText)
                    .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                    .motion(.number, value: elapsedText)

                Text("\(l10n.sleepStartedAtPrefix) \(startedClock)")
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette, strokeColor: palette.tintSleepInk)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("\(l10n.sleepInProgressTitle), \(l10n.sleepStartedAtPrefix) \(startedClock)")
            .accessibilityValue(spokenDuration)
        }
    }

    private var startTimeCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            CaptureSectionLabel(text: l10n.sleepStartLabel, palette: palette)

            DatePicker(
                l10n.sleepStartLabel,
                selection: $activeStartEdit,
                in: ...maxAllowedDate,
                displayedComponents: [.date, .hourAndMinute]
            )
            .labelsHidden()
            .tint(palette.accent)
            .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
    }

    private var stopSleepButton: some View {
        SaveMomentButton(
            title: l10n.sleepStopAction,
            palette: palette,
            isDisabled: store.isSubmitting || isFinishingSave,
            onCommit: {
                finishingDraft = store.home.activeSleep
                let didUpdate = await store.updateActiveSleep(startedAtUtc: activeStartEdit, tags: activeTags)
                guard didUpdate else {
                    finishingDraft = nil
                    return false
                }
                let didStop = await store.stopSleep(note: sanitizeCaptureNote(stopNote))
                if didStop {
                    isFinishingSave = true
                } else {
                    finishingDraft = nil
                }
                return didStop
            },
            onCommittedDismiss: { dismiss() }
        )
    }

    private var updateStartButton: some View {
        SaveMomentButton(
            title: l10n.sleepUpdateStartButton,
            palette: palette,
            variant: .secondary,
            alignment: .leading,
            isDisabled: store.isSubmitting || isFinishingSave,
            onCommit: {
                let didUpdate = await store.updateActiveSleep(startedAtUtc: activeStartEdit, tags: activeTags)
                if didUpdate { isFinishingSave = true }
                return didUpdate
            },
            onCommittedDismiss: { dismiss() }
        )
    }

    private var discardSleepButton: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button(role: .destructive) {
            discardHapticCount += 1
            Task {
                await store.discardSleep()
                dismiss()
            }
        } label: {
            Text(l10n.sleepDiscardTimerAction)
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

    private func formatHoursMinutesSeconds(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        return String(format: "%02d:%02d:%02d", total / 3600, (total % 3600) / 60, total % 60)
    }
}
