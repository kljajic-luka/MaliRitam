import LittleRhythmCore
import SwiftUI

/// Sheet for adjusting start time, tagging, stopping, or discarding an active sleep timer.
public struct EditActiveSleepSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss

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

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        CaptureSheetScaffold(
            store: store,
            palette: palette,
            title: l10n.sleepEditActiveTitle,
            didCommit: isFinishingSave
        ) {
            if let draft = store.home.activeSleep ?? finishingDraft {
                activeTimerHeader(draft: draft)
            }

            if let resumedMeta = store.activeResumedSleepMeta, resumedMeta.gapSeconds >= 60 {
                ResumedTimerGapToggleChip(meta: resumedMeta, kind: .sleep, store: store, palette: palette)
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

            CaptureNoteInputSection(
                title: l10n.noteOptionalTitle,
                placeholder: l10n.notePlaceholder,
                text: $stopNote,
                palette: palette
            )

            discardSleepButton
        }
        .onChange(of: store.home.activeSleep?.startedAtUtc) { _, newStart in
            if let newStart { activeStartEdit = newStart }
        }
    }

    private func activeTimerHeader(draft: ActiveSleepDraft) -> some View {
        let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: store.currentTimeZone)

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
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
                LiveActiveReduceMotionBadge(
                    title: l10n.homeDanasSleepActive,
                    tint: palette.tintSleepInk,
                    palette: palette
                )
            }

            LiveSleepElapsedText(
                draft: draft,
                store: store,
                palette: palette,
                locale: locale,
                textStyle: .largeTitle
            )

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
    }

    private var startTimeCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            CaptureSectionLabel(text: l10n.sleepStartLabel, palette: palette)

            MagneticBackfillScrubber(
                date: $activeStartEdit,
                now: store.currentNow,
                maxDate: store.currentNow,
                pickerMaxDate: maxAllowedDate,
                stepMinutes: store.preferences.manualTimeStepMinutes,
                timeZone: store.currentTimeZone,
                palette: palette,
                l10n: l10n,
                haptics: store.haptics,
                hapticsEnabled: store.preferences.hapticsEnabled
            )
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
                if didUpdate {
                    isFinishingSave = true
                    if let draft = store.home.activeSleep { store.confirmEditSaved(id: draft.id) }
                }
                return didUpdate
            },
            onCommittedDismiss: { dismiss() }
        )
    }

    private var discardSleepButton: some View {
        let isResumed = store.activeResumedSleepMeta != nil
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button(role: isResumed ? nil : .destructive) {
            if !isResumed {
                discardHapticCount += 1
            }
            isFinishingSave = true
            Task {
                await store.discardSleep()
                dismiss()
            }
        } label: {
            Text(
                isResumed
                    ? l10n.cancelResumeKeepSavedAction
                    : l10n.sleepDiscardTimerAction
            )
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
}
