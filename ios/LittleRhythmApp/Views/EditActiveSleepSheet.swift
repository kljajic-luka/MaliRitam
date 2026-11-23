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

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._activeStartEdit = State(initialValue: store.home.activeSleep?.startedAtUtc ?? store.currentNow)
        self._activeTags = State(initialValue: store.home.activeSleep?.tags ?? [])
    }

    private var l10n: L10n { store.l10n }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        CaptureSheetScaffold(store: store, palette: palette, title: l10n.sleepEditActiveTitle) {
            startTimeCard

            SleepTagSelector(
                selectedTags: $activeTags,
                palette: palette,
                l10n: l10n
            )

            updateStartButton

            CaptureNoteInputSection(title: l10n.noteOptionalTitle, text: $stopNote, palette: palette)

            stopSleepButton

            discardSleepButton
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

    private var updateStartButton: some View {
        Button {
            Task {
                let didUpdate = await store.updateActiveSleep(startedAtUtc: activeStartEdit, tags: activeTags)
                if didUpdate { dismiss() }
            }
        } label: {
            Text(l10n.sleepUpdateStartButton)
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: 52
            )
        )
        .disabled(store.isSubmitting)
    }

    private var stopSleepButton: some View {
        Button {
            Task {
                let didUpdate = await store.updateActiveSleep(startedAtUtc: activeStartEdit, tags: activeTags)
                guard didUpdate else { return }
                let didStop = await store.stopSleep(note: sanitizeCaptureNote(stopNote))
                if didStop { dismiss() }
            }
        } label: {
            Text(l10n.sleepStopAction)
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: 52
            )
        )
        .disabled(store.isSubmitting)
    }

    private var discardSleepButton: some View {
        Button {
            Task {
                await store.discardSleep()
                dismiss()
            }
        } label: {
            Text(l10n.sleepDiscardTimerAction)
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: 52,
                foregroundColor: palette.warningAccent
            )
        )
        .disabled(store.isSubmitting)
    }
}
