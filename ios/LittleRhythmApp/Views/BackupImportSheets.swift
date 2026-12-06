import LittleRhythmCore
import SwiftUI
import UniformTypeIdentifiers

private enum ActiveImportFileKind {
    case jsonRestore
    case legacyWebJSON
    case externalCSV

    var contentTypes: [UTType] {
        switch self {
        case .jsonRestore:
            return [.json, .data]
        case .legacyWebJSON:
            return [.json]
        case .externalCSV:
            return [.commaSeparatedText, .plainText]
        }
    }
}

private enum BackupOperation: Equatable {
    case export
    case restoreJSON
    case importLegacy
    case importCSV
}

/// Full JSON Backup/Restore (with optional AES-GCM passphrase), Legacy Mali Ritam Web JSON Importer,
/// and Free Nara Baby / Huckleberry CSV Importer.
public struct BackupImportSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    // JSON Backup Export
    @State private var exportPassphrase: String = ""
    @State private var exportPassphraseConfirm: String = ""
    @State private var preparedBackupURL: URL? = nil

    // Single coordinated fileImporter
    @State private var activeImportKind: ActiveImportFileKind = .jsonRestore
    @State private var isImporterPresented: Bool = false

    // JSON Restore
    @State private var jsonRestoreData: Data? = nil
    @State private var jsonRestoreFilename: String? = nil
    @State private var jsonRestorePassphrase: String = ""
    @State private var jsonRestoreMode: BackupRestoreMode = .merge
    @State private var jsonRestorePreview: DecodedBackupPreview? = nil
    @State private var jsonNeedsPassphrase: Bool = false
    @State private var showReplaceAllFirstAlert: Bool = false
    @State private var showReplaceAllSecondAlert: Bool = false

    // Legacy Web JSON Importer
    @State private var legacyWebData: Data? = nil
    @State private var legacyWebFilename: String? = nil
    @State private var legacyOptions = LegacyWebImportOptions(
        includeSampleData: false,
        importCareTherapy: true,
        importBabyProfile: false
    )
    @State private var legacyPreview: LegacyWebImportPreview? = nil

    // External CSV Importer (Nara Baby / Huckleberry)
    @State private var externalCSVPreview: CSVImportPreview? = nil
    @State private var externalCSVFilename: String? = nil

    // Feedback
    @State private var activeOperation: BackupOperation? = nil
    @State private var localError: String? = nil
    @State private var statusBanner: String? = nil

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var isBusy: Bool { store.isSubmitting || activeOperation != nil }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                    if let errorText = localError ?? store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorText,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            localError = nil
                            store.dismissError()
                        }
                    }

                    if let statusBanner {
                        Text(statusBanner)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.accent)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .nurseryCard(palette: palette, strokeColor: palette.accent)
                    }

                    jsonBackupExportSection
                    jsonRestoreSection
                    legacyWebImporterSection
                    externalCSVImporterSection
                    SettingsLegalLinksSection(l10n: l10n, palette: palette)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(pick("Rezervna kopija i uvoz", "Backup & import"))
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
                allowedContentTypes: activeImportKind.contentTypes,
                allowsMultipleSelection: false
            ) { result in
                handleFileSelection(result)
            }
            .alert(
                pick("Zameniti sve lokalne podatke?", "Replace all local records?"),
                isPresented: $showReplaceAllFirstAlert
            ) {
                Button(l10n.cancelAction, role: .cancel) {}
                Button(pick("Nastavi ka zameni", "Continue to replace"), role: .destructive) {
                    showReplaceAllSecondAlert = true
                }
            } message: {
                Text(
                    pick(
                        "Režim zamene briše postojeće zapise na ovom telefonu i zamenjuje ih sadržajem rezervne kopije.",
                        "Replace mode deletes existing records on this phone and replaces them with the backup contents."
                    )
                )
            }
            .alert(
                pick("Potvrdi zamenu svih podataka", "Confirm replacing all data"),
                isPresented: $showReplaceAllSecondAlert
            ) {
                Button(l10n.cancelAction, role: .cancel) {}
                Button(pick("Zameni sve", "Replace all"), role: .destructive) {
                    Task { await commitJSONRestore() }
                }
            } message: {
                Text(
                    pick(
                        "Ova radnja je nepovratna. Postojeći unosi koji nisu u izabranoj kopiji biće trajno uklonjeni.",
                        "This can't be undone. Existing entries that aren't in the selected backup will be permanently removed."
                    )
                )
            }
            .onDisappear {
                store.dismissError()
                DatabaseLocator.purgeTemporaryExportFiles()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    // MARK: - 1. JSON Backup Export

    private var jsonBackupExportSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Izvoz pune rezervne kopije (JSON)", "Export full backup (JSON)"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(
                    l10n.lastBackupStatusText(
                        date: store.preferences.lastBackupExportedAtUtc,
                        timeZone: store.currentTimeZone
                    )
                )
                .font(.footnote.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

                Text(
                    pick(
                        "Ostavi lozinku praznu za običan JSON ili unesi lozinku (najmanje 6 znakova) za šifrovanu kopiju.",
                        "Leave passphrase blank for plain JSON, or enter a passphrase (at least 6 characters) for an encrypted backup."
                    )
                )
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

                SecureField(
                    "",
                    text: $exportPassphrase,
                    prompt: Text(pick("Opciona lozinka (min 6 znakova)", "Optional passphrase (min 6 chars)")).foregroundStyle(palette.secondaryText)
                )
                .textFieldStyle(.plain)
                .foregroundStyle(palette.primaryText)
                .padding(NotebookSpacing.sm)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .onChange(of: exportPassphrase) { _, newValue in
                    if newValue.isEmpty {
                        exportPassphraseConfirm = ""
                    }
                }

                if !exportPassphrase.isEmpty {
                    SecureField(
                        "",
                        text: $exportPassphraseConfirm,
                        prompt: Text(pick("Potvrdi lozinku", "Confirm passphrase")).foregroundStyle(palette.secondaryText)
                    )
                    .textFieldStyle(.plain)
                    .foregroundStyle(palette.primaryText)
                    .padding(NotebookSpacing.sm)
                    .frame(minHeight: NotebookSpacing.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                }

                Button {
                    Task { await prepareExportBackup() }
                } label: {
                    Text(pick("Pripremi JSON kopiju", "Prepare JSON backup"))
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )
                .disabled(isBusy)

                if activeOperation == .export {
                    cryptoWorkingRow(status: l10n.backupPreparingStatus)
                }

                if let url = preparedBackupURL {
                    ShareLink(item: url) {
                        Label(
                            pick("Podeli ili sačuvaj kopiju", "Share or save backup"),
                            systemImage: "square.and.arrow.up"
                        )
                        .titleRounded(.headline)
                        .foregroundStyle(palette.onAccentText)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                        .padding(.horizontal, NotebookSpacing.md)
                        .padding(.vertical, NotebookSpacing.sm)
                        .background(
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .fill(palette.accent)
                        )
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func prepareExportBackup() async {
        guard !isBusy else { return }
        localError = nil
        statusBanner = nil
        preparedBackupURL = nil

        let trimmedPass = exportPassphrase.trimmingCharacters(in: .whitespacesAndNewlines)
        let passphraseArg: String?
        if exportPassphrase.isEmpty {
            passphraseArg = nil
        } else {
            if trimmedPass.isEmpty {
                localError = l10n.errorMessage(for: BackupCryptoError.emptyPassphrase)
                return
            }
            if trimmedPass.count < BackupCrypto.minPassphraseLength {
                localError = l10n.errorMessage(
                    for: BackupCryptoError.passphraseTooShort(minLength: BackupCrypto.minPassphraseLength)
                )
                return
            }
            if exportPassphrase != exportPassphraseConfirm {
                localError = pick(
                    "Lozinke se ne poklapaju.",
                    "The passphrases don't match."
                )
                return
            }
            passphraseArg = trimmedPass
        }

        activeOperation = .export
        defer { activeOperation = nil }

        if let url = await store.prepareJSONBackupFile(passphrase: passphraseArg) {
            preparedBackupURL = url
            statusBanner = passphraseArg == nil
                ? pick("Nešifrovana JSON kopija je spremna za deljenje.", "Plain JSON backup is ready to share.")
                : pick("Šifrovana rezervna kopija je spremna za deljenje.", "Encrypted backup is ready to share.")
        }
    }

    // MARK: - 2. JSON Restore

    private var jsonRestoreSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Vraćanje iz JSON rezervne kopije", "Restore from JSON backup"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        restoreModeChip(.merge, title: pick("Spoji sa postojećim", "Merge with existing"))
                        restoreModeChip(.replaceAll, title: pick("Zameni sve", "Replace all"))
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        restoreModeChip(.merge, title: pick("Spoji sa postojećim", "Merge with existing"))
                        restoreModeChip(.replaceAll, title: pick("Zameni sve", "Replace all"))
                    }
                }

                Text(jsonRestoreMode == .merge ? l10n.backupRestoreMergeHelper : l10n.backupRestoreReplaceHelper)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    localError = nil
                    statusBanner = nil
                    activeImportKind = .jsonRestore
                    isImporterPresented = true
                } label: {
                    Text(pick("Izaberi JSON kopiju", "Choose JSON backup"))
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                if let filename = jsonRestoreFilename {
                    Text(filename)
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                }

                if jsonNeedsPassphrase {
                    SecureField(
                        "",
                        text: $jsonRestorePassphrase,
                        prompt: Text(pick("Unesi lozinku kopije", "Enter backup passphrase")).foregroundStyle(palette.secondaryText)
                    )
                    .textFieldStyle(.plain)
                    .foregroundStyle(palette.primaryText)
                    .padding(NotebookSpacing.sm)
                    .frame(minHeight: NotebookSpacing.minHitTarget)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )

                    Button(pick("Otključaj i prikaži pregled", "Unlock & preview")) {
                        decodeJSONRestorePreview()
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: true,
                            accent: palette.accent
                        )
                    )
                }

                if let preview = jsonRestorePreview {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        Text(
                            preview.wasEncrypted
                                ? pick("Šifrovana kopija uspešno otključana", "Encrypted backup unlocked")
                                : pick("Pregled rezervne kopije", "Backup preview")
                        )
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)

                        Text(
                            pick(
                                "Profili: \(preview.babyCount) · Događaji: \(preview.eventCount) · Stavke nege: \(preview.careItemCount) · Unosi nege: \(preview.careEntryCount)",
                                "Profiles: \(preview.babyCount) · Events: \(preview.eventCount) · Care items: \(preview.careItemCount) · Care entries: \(preview.careEntryCount)"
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

                    Button {
                        if jsonRestoreMode == .replaceAll {
                            showReplaceAllFirstAlert = true
                        } else {
                            Task { await commitJSONRestore() }
                        }
                    } label: {
                        Text(
                            jsonRestoreMode == .merge
                                ? pick("Potvrdi spajanje kopije", "Confirm merge restore")
                                : pick("Zameni sve podatke kopijom", "Replace all data from backup")
                        )
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: jsonRestoreMode == .replaceAll ? palette.warningAccent : palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .disabled(isBusy)

                    if activeOperation == .restoreJSON {
                        cryptoWorkingRow(status: l10n.backupImportingStatus)
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func restoreModeChip(_ mode: BackupRestoreMode, title: String) -> some View {
        Button {
            jsonRestoreMode = mode
            if jsonRestoreData != nil {
                decodeJSONRestorePreview()
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: jsonRestoreMode == mode,
                accent: palette.accent
            )
        )
    }

    private func decodeJSONRestorePreview() {
        guard let data = jsonRestoreData else { return }
        localError = nil
        let trimmedPass = jsonRestorePassphrase.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            let preview = try store.previewJSONBackup(
                data: data,
                passphrase: trimmedPass.isEmpty ? nil : trimmedPass,
                mode: jsonRestoreMode
            )
            jsonRestorePreview = preview
            jsonNeedsPassphrase = false
        } catch {
            jsonRestorePreview = nil
            switch error {
            case JSONBackupError.passphraseRequired:
                jsonNeedsPassphrase = true
                localError = pick(
                    "Ova rezervna kopija je šifrovana. Unesi lozinku da nastaviš.",
                    "This backup is encrypted. Enter the passphrase to continue."
                )
            case BackupCryptoError.authenticationFailed,
                 BackupCryptoError.passphraseTooShort,
                 BackupCryptoError.emptyPassphrase:
                jsonNeedsPassphrase = true
                localError = importErrorMessage(for: error)
            default:
                jsonNeedsPassphrase = false
                localError = importErrorMessage(for: error)
            }
        }
    }

    private func commitJSONRestore() async {
        guard !isBusy, let preview = jsonRestorePreview else { return }
        localError = nil
        activeOperation = .restoreJSON
        defer { activeOperation = nil }
        if let result = await store.restoreJSONBackup(preview, mode: jsonRestoreMode) {
            statusBanner = pick(
                "Vraćanje završeno: \(result.restoredEvents) događaja i \(result.restoredCareEntries) unosa nege.",
                "Restore complete: \(result.restoredEvents) events and \(result.restoredCareEntries) care entries."
            )
            jsonRestorePreview = nil
            jsonRestoreData = nil
            jsonRestoreFilename = nil
            jsonRestorePassphrase = ""
            jsonNeedsPassphrase = false
        }
    }

    // MARK: - 3. Legacy Web App JSON Importer

    private var legacyWebImporterSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Uvoz iz Mali Ritam Web aplikacije (JSON)", "Import from Mali Ritam Web App (JSON)"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Toggle(
                    pick("Uključi probne podatke", "Include sample data"),
                    isOn: $legacyOptions.includeSampleData
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .onChange(of: legacyOptions.includeSampleData) { _, _ in
                    Task { await refreshLegacyPreviewIfLoaded() }
                }

                Toggle(
                    pick("Uvezi ličnu evidenciju nege", "Import private care records"),
                    isOn: $legacyOptions.importCareTherapy
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .onChange(of: legacyOptions.importCareTherapy) { _, _ in
                    Task { await refreshLegacyPreviewIfLoaded() }
                }

                Toggle(
                    pick("Uvezi profil bebe (nadimak/jedinica)", "Import baby profile (nickname/unit)"),
                    isOn: $legacyOptions.importBabyProfile
                )
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .onChange(of: legacyOptions.importBabyProfile) { _, _ in
                    Task { await refreshLegacyPreviewIfLoaded() }
                }

                Button {
                    localError = nil
                    statusBanner = nil
                    activeImportKind = .legacyWebJSON
                    isImporterPresented = true
                } label: {
                    Text(pick("Izaberi Web JSON datoteku", "Choose Web JSON file"))
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                if let filename = legacyWebFilename {
                    Text(filename)
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                }

                if let preview = legacyPreview {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        Text(pick("Pregled za uvoz", "Import preview"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)

                        Text(
                            pick(
                                "Novi događaji: \(preview.mappedEventCount) · Unosi nege: \(preview.mappedCareEntryCount) · Preskočeni probni: \(preview.sampleSkippedCount) · Duplikati: \(preview.duplicateCount) · Neispravni redovi: \(preview.invalidRowCount)",
                                "New events: \(preview.mappedEventCount) · Care entries: \(preview.mappedCareEntryCount) · Sample skipped: \(preview.sampleSkippedCount) · Duplicates: \(preview.duplicateCount) · Invalid rows: \(preview.invalidRowCount)"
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

                    Button {
                        Task { await commitLegacyWebImport(preview) }
                    } label: {
                        Text(pick("Potvrdi Web uvoz", "Confirm Web import"))
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .disabled(isBusy)

                    if activeOperation == .importLegacy {
                        cryptoWorkingRow(status: l10n.backupImportingStatus)
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func refreshLegacyPreviewIfLoaded() async {
        guard let data = legacyWebData else { return }
        do {
            legacyPreview = try await store.previewLegacyWebImport(data: data, options: legacyOptions)
            localError = nil
        } catch {
            legacyPreview = nil
            localError = importErrorMessage(for: error)
        }
    }

    private func commitLegacyWebImport(_ preview: LegacyWebImportPreview) async {
        guard !isBusy else { return }
        localError = nil
        activeOperation = .importLegacy
        defer { activeOperation = nil }
        if let res = await store.commitLegacyWebImport(preview) {
            statusBanner = pick(
                "Web uvoz završen: \(res.insertedEvents) događaja i \(res.insertedCareEntries) unosa nege.",
                "Web import complete: \(res.insertedEvents) events and \(res.insertedCareEntries) care entries."
            )
            legacyPreview = nil
            legacyWebData = nil
            legacyWebFilename = nil
        }
    }

    // MARK: - 4. Free Nara Baby / Huckleberry CSV Importer

    private var externalCSVImporterSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Besplatan uvoz iz Nara Baby / Huckleberry (CSV)", "Free import from Nara Baby / Huckleberry (CSV)"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(
                    pick(
                        "Automatski prepoznaje Nara Baby ili Huckleberry CSV datoteke i uvozi spavanje, hranjenje i pelene sa zaštitom od duplikata.",
                        "Automatically detects Nara Baby or Huckleberry CSV exports and imports sleep, feeds, and diapers with duplicate protection."
                    )
                )
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

                Button {
                    localError = nil
                    statusBanner = nil
                    activeImportKind = .externalCSV
                    isImporterPresented = true
                } label: {
                    Text(pick("Izaberi CSV datoteku", "Choose CSV file"))
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )

                if let filename = externalCSVFilename {
                    Text(filename)
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                }

                if let preview = externalCSVPreview {
                    let sourceName = preview.detectedSource == .naraBaby ? "Nara Baby" : "Huckleberry"
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        Text(pick("Prepoznat izvor: \(sourceName)", "Detected source: \(sourceName)"))
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)

                        Text(
                            pick(
                                "Pronađeni unosi: \(preview.mappedCount) · Preskočeno (nepodržano): \(preview.skippedUnsupportedCount) · Duplikati: \(preview.duplicateCount) · Neispravni: \(preview.invalidRowCount)",
                                "Mapped entries: \(preview.mappedCount) · Skipped (unsupported): \(preview.skippedUnsupportedCount) · Duplicates: \(preview.duplicateCount) · Invalid: \(preview.invalidRowCount)"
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

                    Button {
                        Task { await commitExternalCSVImport(preview) }
                    } label: {
                        Text(pick("Potvrdi CSV uvoz", "Confirm CSV import"))
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .disabled(isBusy)

                    if activeOperation == .importCSV {
                        cryptoWorkingRow(status: l10n.backupImportingStatus)
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func commitExternalCSVImport(_ preview: CSVImportPreview) async {
        guard !isBusy else { return }
        localError = nil
        activeOperation = .importCSV
        defer { activeOperation = nil }
        if let res = await store.commitExternalCSVImport(preview) {
            statusBanner = pick(
                "CSV uvoz završen: \(res.insertedEvents) novih unosa.",
                "CSV import complete: \(res.insertedEvents) new entries."
            )
            externalCSVPreview = nil
            externalCSVFilename = nil
        }
    }

    private func cryptoWorkingRow(status: String) -> some View {
        HStack(spacing: NotebookSpacing.sm) {
            MascotView(state: .resting, palette: palette, size: 48)
            Text(status)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
        .accessibilityElement(children: .combine)
    }

    // MARK: - File Import Handler

    private func importErrorMessage(for error: Error) -> String {
        if error is JSONBackupError
            || error is BackupCryptoError
            || error is LegacyWebImportError
            || error is ExternalCSVImportError
            || error is ValidationError
            || error is CareValidationError
            || error is StorageError {
            return l10n.errorMessage(for: error)
        }
        return pick(
            "Izabrana datoteka nije mogla da se učita.",
            "Couldn't read the selected file."
        )
    }

    private func handleFileSelection(_ result: Result<[URL], Error>) {
        switch result {
        case .failure(let error):
            localError = importErrorMessage(for: error)
        case .success(let urls):
            guard let url = urls.first else { return }
            Task { await loadPickedFile(url: url) }
        }
    }

    private func loadPickedFile(url: URL) async {
        localError = nil
        statusBanner = nil

        switch activeImportKind {
        case .jsonRestore:
            jsonRestorePreview = nil
            jsonNeedsPassphrase = false
            jsonRestorePassphrase = ""
            jsonRestoreData = nil
            jsonRestoreFilename = nil
        case .legacyWebJSON:
            legacyPreview = nil
            legacyWebData = nil
            legacyWebFilename = nil
        case .externalCSV:
            externalCSVPreview = nil
            externalCSVFilename = nil
        }

        let accessed = url.startAccessingSecurityScopedResource()
        defer {
            if accessed {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let maxBytes = JSONBackupCodec.maxImportBytes
            if let fileSize = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
               fileSize > maxBytes {
                throw JSONBackupError.payloadTooLarge(maxBytes: maxBytes)
            }
            let handle = try FileHandle(forReadingFrom: url)
            defer { try? handle.close() }
            let data = try handle.read(upToCount: maxBytes + 1) ?? Data()
            if data.count > maxBytes {
                throw JSONBackupError.payloadTooLarge(maxBytes: maxBytes)
            }
            let filename = url.lastPathComponent

            switch activeImportKind {
            case .jsonRestore:
                jsonRestoreData = data
                jsonRestoreFilename = filename
                decodeJSONRestorePreview()

            case .legacyWebJSON:
                legacyWebFilename = filename
                let preview = try await store.previewLegacyWebImport(data: data, options: legacyOptions)
                legacyWebData = data
                legacyPreview = preview

            case .externalCSV:
                externalCSVFilename = filename
                externalCSVPreview = try await store.previewExternalCSVImport(data: data)
            }
        } catch {
            localError = importErrorMessage(for: error)
        }
    }
}
