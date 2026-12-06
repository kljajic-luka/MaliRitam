import LittleRhythmCore
import SwiftUI
import UniformTypeIdentifiers

/// Calm Settings modal for migrating Nara Baby or Huckleberry CSV logs locally.
struct OnboardingCSVImportSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onImported: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var isImporterPresented = false
    @State private var filename: String?
    @State private var preview: CSVImportPreview?
    @State private var localError: String?
    @State private var isImporting = false

    private var l10n: L10n { store.l10n }
    private var isBusy: Bool { store.isSubmitting || isImporting }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorText = localError ?? store.lastErrorMessage {
                        InlineErrorBanner(message: errorText, closeTitle: l10n.closeAction, palette: palette) {
                            localError = nil
                            store.dismissError()
                        }
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        Text(l10n.onboardingCSVSheetDescription)
                            .font(.footnote)
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        Button {
                            localError = nil
                            isImporterPresented = true
                        } label: {
                            Text(l10n.onboardingCSVChooseFileAction).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(
                            NotebookSecondaryActionRowStyle(
                                palette: palette,
                                minHeight: NotebookSpacing.actionRowMinHeight,
                                foregroundColor: palette.accent
                            )
                        )
                        .disabled(isBusy)

                        if isBusy {
                            MascotWorkingRow(status: l10n.csvImportingStatus, palette: palette)
                        }

                        if let filename {
                            Text(filename).calmCaption().foregroundStyle(palette.secondaryText)
                        }

                        if let preview {
                            previewCard(preview)
                            Button {
                                Task { await commitImport(preview) }
                            } label: {
                                Text(l10n.onboardingCSVConfirmAction)
                            }
                            .buttonStyle(
                                NurseryPrimaryButtonStyle(
                                    backgroundColor: palette.accent,
                                    foregroundColor: palette.onAccentText,
                                    minHeight: NotebookSpacing.actionRowMinHeight
                                )
                            )
                            .disabled(isBusy)
                        }
                    }
                    .nurseryCard(palette: palette)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.onboardingCSVSheetTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) {
                        store.dismissError()
                        dismiss()
                    }
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .fileImporter(
                isPresented: $isImporterPresented,
                allowedContentTypes: [.commaSeparatedText, .plainText],
                allowsMultipleSelection: false
            ) { result in
                handleSelection(result)
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func previewCard(_ preview: CSVImportPreview) -> some View {
        let sourceName = preview.detectedSource == .naraBaby ? "Nara Baby" : "Huckleberry"
        return VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.onboardingCSVDetectedSource(sourceName))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
            Text(
                l10n.onboardingCSVPreviewSummary(
                    mapped: preview.mappedCount,
                    skipped: preview.skippedUnsupportedCount,
                    duplicates: preview.duplicateCount,
                    invalid: preview.invalidRowCount
                )
            )
            .font(.footnote)
            .monospacedDigit()
            .foregroundStyle(palette.secondaryText)
        }
        .padding(NotebookSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
    }

    private func handleSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            localError = errorText(for: error)
        case .success(let urls):
            guard let url = urls.first else { return }
            Task { await loadCSV(url: url) }
        }
    }

    private func loadCSV(url: URL) async {
        isImporting = true
        defer { isImporting = false }
        localError = nil
        preview = nil
        filename = nil
        let accessed = url.startAccessingSecurityScopedResource()
        defer { if accessed { url.stopAccessingSecurityScopedResource() } }
        do {
            let maxBytes = JSONBackupCodec.maxImportBytes
            if let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize, size > maxBytes {
                throw JSONBackupError.payloadTooLarge(maxBytes: maxBytes)
            }
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: maxBytes + 1) ?? Data()
            if data.count > maxBytes { throw JSONBackupError.payloadTooLarge(maxBytes: maxBytes) }
            filename = url.lastPathComponent
            preview = try await store.previewExternalCSVImport(data: data)
        } catch {
            localError = errorText(for: error)
        }
    }

    private func commitImport(_ preview: CSVImportPreview) async {
        guard !isBusy else { return }
        localError = nil
        isImporting = true
        defer { isImporting = false }
        if let result = await store.commitExternalCSVImport(preview) {
            onImported(result.insertedEvents)
            dismiss()
        }
    }

    private func errorText(for error: Error) -> String {
        if error is JSONBackupError || error is ExternalCSVImportError || error is ValidationError
            || error is StorageError
        {
            return l10n.errorMessage(for: error)
        }
        return l10n.onboardingCSVReadError
    }
}
