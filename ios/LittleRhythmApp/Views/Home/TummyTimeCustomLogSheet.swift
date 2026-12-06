import LittleRhythmCore
import SwiftUI

struct TummyTimeCustomLogSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @State private var durationMinutes = 5
    @State private var minutesAgoChoice: Int? = 0
    @State private var customDate: Date
    @State private var noteText = ""

    init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._durationMinutes = State(initialValue: store.preferences.lastTummyTimeMinutes ?? 5)
        self._customDate = State(initialValue: store.currentNow)
    }

    private var l10n: L10n { store.l10n }

    private var selectedOffset: QuickTimeOffset {
        switch minutesAgoChoice {
        case 0: return .now
        case let minutes? where minutes > 0: return .minutesAgo(minutes)
        default: return .custom(customDate)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                formContent
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.tummyTimeCustomTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private var formContent: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            if let errorMessage = store.lastErrorMessage {
                InlineErrorBanner(
                    message: errorMessage,
                    closeTitle: l10n.closeAction,
                    palette: palette
                ) {
                    store.dismissError()
                }
            }

            durationSection

            offsetChipsGrid

            if minutesAgoChoice == nil {
                DatePicker(
                    l10n.timeSectionTitle,
                    selection: $customDate,
                    in: ...store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds)),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
                .tint(palette.accent)
                .monospacedDigit()
            }

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.noteOptionalTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                notebookTextField(l10n.notePlaceholder, text: $noteText, palette: palette)
            }

            saveButton
        }
    }

    private var durationSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.tummyTimeMinutesLabel)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            Stepper(
                value: $durationMinutes,
                in: EventValidator.minTummyTimeMinutes...EventValidator.maxTummyTimeMinutes,
                step: 1
            ) {
                Text("\(durationMinutes) min")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
            .padding(NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
        }
    }

    private var offsetChipsGrid: some View {
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)],
            alignment: .leading,
            spacing: NotebookSpacing.xs
        ) {
            offsetChip(title: l10n.offsetNow, value: 0)
            offsetChip(title: l10n.offset5m, value: 5)
            offsetChip(title: l10n.offset15m, value: 15)
            offsetChip(title: l10n.offset30m, value: 30)
            offsetChip(title: l10n.offsetCustom, value: nil)
        }
    }

    private var saveButton: some View {
        Button {
            Task {
                let cleanNote = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
                let didSave = await store.logTummyTime(
                    offset: selectedOffset,
                    durationMinutes: durationMinutes,
                    note: cleanNote.isEmpty ? nil : cleanNote
                )
                if didSave {
                    await store.recordLastTummyTimeMinutes(durationMinutes)
                    dismiss()
                }
            }
        } label: {
            Text(l10n.saveAction)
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

    private func offsetChip(title: String, value: Int?) -> some View {
        Button(title) {
            minutesAgoChoice = value
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: minutesAgoChoice == value,
                accent: palette.accent
            )
        )
    }
}
