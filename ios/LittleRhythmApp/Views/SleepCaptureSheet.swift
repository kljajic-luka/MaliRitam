import LittleRhythmCore
import SwiftUI

/// Sleep timer start and completed-sleep backfill capture sheet.
public struct SleepCaptureSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let editingActiveSleep: Bool

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var showsActiveSleepEditor: Bool
    @State private var showEarlierTime = false
    @State private var showCompletedBackfill = false
    @State private var offsetChoice: QuickOffsetChoice = .now
    @State private var customTimerStart: Date
    @State private var timerTags: [SleepTag] = []

    @State private var completedStart: Date
    @State private var completedEnd: Date
    @State private var completedTags: [SleepTag] = []
    @State private var completedNote = ""
    @State private var isFinishingSave = false

    public init(
        store: AppStore,
        palette: NurseryPalette,
        editingActiveSleep: Bool
    ) {
        self.store = store
        self.palette = palette
        self.editingActiveSleep = editingActiveSleep
        let now = store.currentNow
        self._showsActiveSleepEditor = State(initialValue: editingActiveSleep || store.home.activeSleep != nil)
        self._customTimerStart = State(initialValue: now)
        self._completedStart = State(initialValue: now.addingTimeInterval(-3600))
        self._completedEnd = State(initialValue: now)
    }

    private var l10n: L10n { store.l10n }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        if showsActiveSleepEditor {
            EditActiveSleepSheet(store: store, palette: palette)
        } else {
            CaptureSheetScaffold(store: store, palette: palette, title: l10n.actionSleep, didCommit: isFinishingSave) {
                idleSleepSection
            }
        }
    }

    private var idleSleepSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            SaveMomentButton(
                title: l10n.sleepStartButton,
                palette: palette,
                isDisabled: store.isSubmitting || isFinishingSave,
                onCommit: { await commitStartSleep() },
                onCommittedDismiss: { dismiss() }
            )
            .accessibilityIdentifier("sleep.sheet.startTimer")

            EarlierTimeDisclosureSection(
                isExpanded: $showEarlierTime,
                choice: $offsetChoice,
                customDate: $customTimerStart,
                now: store.currentNow,
                maxDate: maxAllowedDate,
                stepMinutes: store.preferences.manualTimeStepMinutes,
                timeZone: store.currentTimeZone,
                palette: palette,
                l10n: l10n,
                haptics: store.haptics,
                hapticsEnabled: store.preferences.hapticsEnabled
            )

            SleepTagSelector(
                selectedTags: $timerTags,
                palette: palette,
                l10n: l10n
            )

            NotebookHairlineDivider(palette: palette)

            completedBackfillDisclosure
        }
    }

    private var isCompletedRangeValid: Bool {
        completedEnd > completedStart
    }

    private var completedDurationHelperText: String {
        guard isCompletedRangeValid else { return l10n.sleepInvalidRangeHelper }
        let formatted = SerbianFormatter.formatDuration(
            seconds: completedEnd.timeIntervalSince(completedStart),
            locale: store.preferences.preferredLocale
        )
        return l10n.sleepComputedDurationHelper(formatted)
    }

    private var completedBackfillDisclosure: some View {
        DisclosureGroup(isExpanded: $showCompletedBackfill) {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                VStack(spacing: 0) {
                    datePickerRow(title: l10n.sleepStartLabel, selection: $completedStart)
                    NotebookHairlineDivider(palette: palette)
                    datePickerRow(title: l10n.sleepEndLabel, selection: $completedEnd)
                }
                .notebookLedgerSurface(palette: palette)

                Text(completedDurationHelperText)
                    .calmCaption(weight: isCompletedRangeValid ? .medium : .semibold)
                    .monospacedDigit()
                    .foregroundStyle(isCompletedRangeValid ? palette.secondaryText : palette.warningAccent)
                    .fixedSize(horizontal: false, vertical: true)

                SleepTagSelector(
                    selectedTags: $completedTags,
                    palette: palette,
                    l10n: l10n
                )

                CaptureNoteInputSection(
                    title: l10n.noteOptionalTitle,
                    placeholder: l10n.notePlaceholder,
                    text: $completedNote,
                    palette: palette
                )

                SaveMomentButton(
                    title: l10n.sleepSaveCompletedButton,
                    palette: palette,
                    isDisabled: store.isSubmitting || isFinishingSave || !isCompletedRangeValid,
                    onCommit: { await commitCompletedSleep() },
                    onCommittedDismiss: { dismiss() }
                )
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            Text(l10n.sleepModeCompleted)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
        .motion(.select, value: showCompletedBackfill)
    }

    @ViewBuilder
    private func datePickerRow(title: String, selection: Binding<Date>) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                datePickerLabel(title)
                datePickerControl(title: title, selection: selection)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                datePickerLabel(title)
                Spacer(minLength: NotebookSpacing.xs)
                datePickerControl(title: title, selection: selection)
            }
            .padding(NotebookSpacing.md)
        }
    }

    private func datePickerLabel(_ title: String) -> some View {
        Text(title)
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.primaryText)
            .multilineTextAlignment(.leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func datePickerControl(title: String, selection: Binding<Date>) -> some View {
        DatePicker(
            title,
            selection: selection,
            in: ...maxAllowedDate,
            displayedComponents: [.date, .hourAndMinute]
        )
        .labelsHidden()
        .tint(palette.accent)
        .monospacedDigit()
    }

    @MainActor
    private func commitStartSleep() async -> Bool {
        let startDate = offsetChoice.toQuickTimeOffset(customDate: customTimerStart)
            .resolve(relativeTo: store.currentNow)
        let didStart = await store.startSleep(startedAtUtc: startDate, tags: timerTags)
        if didStart { isFinishingSave = true }
        return didStart
    }

    @MainActor
    private func commitCompletedSleep() async -> Bool {
        let didSave = await store.logCompletedSleep(
            startedAtUtc: completedStart,
            endedAtUtc: completedEnd,
            tags: completedTags,
            note: sanitizeCaptureNote(completedNote)
        )
        if didSave { isFinishingSave = true }
        return didSave
    }
}
