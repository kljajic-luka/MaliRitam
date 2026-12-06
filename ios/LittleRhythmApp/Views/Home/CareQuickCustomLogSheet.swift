import LittleRhythmCore
import SwiftUI

struct CareQuickCustomLogSheet: View {
    let item: CareItem
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @State private var minutesAgoChoice: Int? = 0
    @State private var customDate: Date
    @State private var caregiverName: String
    @State private var noteText = ""
    @State private var showDuplicateConfirm = false

    init(item: CareItem, store: AppStore, palette: NurseryPalette) {
        self.item = item
        self.store = store
        self.palette = palette
        self._customDate = State(initialValue: store.currentNow)
        self._caregiverName = State(initialValue: store.preferences.optionalCaregiverName ?? "")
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
            .navigationTitle(l10n.careCustomTimeTitle)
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
        .confirmationDialog(
            l10n.careDuplicateConfirmTitle,
            isPresented: $showDuplicateConfirm,
            titleVisibility: .visible
        ) {
            Button(l10n.careDuplicateConfirmAction) {
                submit(bypassDuplicate: true)
            }
            Button(l10n.cancelAction, role: .cancel) {}
        } message: {
            Text(l10n.careDuplicateConfirmBody)
        }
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

            Text(item.name)
                .titleRounded(.title3)
                .foregroundStyle(palette.primaryText)

            offsetChipsGrid

            if minutesAgoChoice == nil {
                DatePicker(
                    l10n.timeSectionTitle,
                    selection: $customDate,
                    in: ...store.currentNow.addingTimeInterval(TimeInterval(CareValidator.maxFutureSkewSeconds)),
                    displayedComponents: [.date, .hourAndMinute]
                )
                .datePickerStyle(.compact)
                .tint(palette.accent)
                .monospacedDigit()
            }

            textFieldsSection

            submitButton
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

    @ViewBuilder
    private var textFieldsSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.careCaregiverOptionalTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
            notebookTextField(l10n.careCaregiverOptionalTitle, text: $caregiverName, palette: palette)
        }

        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.noteOptionalTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
            notebookTextField(l10n.notePlaceholder, text: $noteText, palette: palette)
        }
    }

    private var submitButton: some View {
        Button {
            submit(bypassDuplicate: false)
        } label: {
            Text(l10n.careActionButtonTitle(item.actionVerb))
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: NotebookSpacing.actionRowMinHeight
            )
        )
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

    private func submit(bypassDuplicate: Bool) {
        Task {
            let cleanCaregiver = caregiverName.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanNote = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
            let result = await store.logCareEntry(
                itemId: item.id,
                offset: selectedOffset,
                loggedByName: cleanCaregiver.isEmpty ? nil : cleanCaregiver,
                note: cleanNote.isEmpty ? nil : cleanNote,
                bypassDuplicateGuard: bypassDuplicate
            )
            switch result {
            case .success:
                await store.seedCaregiverNameIfUnset(cleanCaregiver)
                dismiss()
            case .failure(let error):
                if case CareValidationError.recentDuplicateEntry = error {
                    showDuplicateConfirm = true
                }
            }
        }
    }
}
