import LittleRhythmCore
import SwiftUI

/// Sheet for editing a private local-only Daily care note entry.
public struct CareEntryEditSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let entry: CareEntry

    @Environment(\.dismiss) private var dismiss
    @State private var recordedAtUtc: Date
    @State private var loggedByDraft: String
    @State private var noteDraft: String

    public init(store: AppStore, palette: NurseryPalette, entry: CareEntry) {
        self.store = store
        self.palette = palette
        self.entry = entry
        self._recordedAtUtc = State(initialValue: entry.recordedAtUtc)
        self._loggedByDraft = State(initialValue: entry.loggedByName ?? "")
        self._noteDraft = State(initialValue: entry.note ?? "")
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(CareValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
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

                    Text(entry.itemNameSnapshot)
                        .titleRounded(.headline)
                        .foregroundStyle(palette.primaryText)

                    timeCard
                    loggedByField
                    noteField
                    saveButton
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.editTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) {
                        store.dismissError()
                        dismiss()
                    }
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                store.dismissError()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private var timeCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.timeSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            DatePicker(
                l10n.timeSectionTitle,
                selection: $recordedAtUtc,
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

    private var loggedByField: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Ko beleži (opciono)", "Logged by (optional)"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            notebookTextField(
                pick("Npr. Mama, Tata", "e.g. Mom, Dad"),
                text: $loggedByDraft,
                palette: palette
            )
        }
    }

    private var noteField: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack {
                Text(pick("Beleška (opciono)", "Note (optional)"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("\(noteDraft.count)/\(CareValidator.maxEntryNoteLength)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(
                        noteDraft.count > CareValidator.maxEntryNoteLength
                            ? palette.warningAccent
                            : palette.secondaryText
                    )
            }

            notebookTextField(
                pick("Kratka beleška", "Short note"),
                text: $noteDraft,
                palette: palette,
                axis: .vertical
            )
            .lineLimit(1...3)
        }
    }

    private var saveButton: some View {
        Button {
            Task {
                let didSave = await store.editCareEntry(
                    id: entry.id,
                    recordedAtUtc: recordedAtUtc,
                    loggedByName: loggedByDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? nil
                        : loggedByDraft,
                    note: noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        ? nil
                        : noteDraft
                )
                if didSave { dismiss() }
            }
        } label: {
            Text(l10n.saveAction)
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
}
