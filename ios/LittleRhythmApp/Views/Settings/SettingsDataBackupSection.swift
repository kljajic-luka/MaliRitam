import LittleRhythmCore
import SwiftUI

/// Native grouped Postcard, Backup, CSV Import & Export sections inside Settings.
struct SettingsDataBackupSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let resetRevision: Int
    let onOpenPostcard: () -> Void
    let onOpenBackupImport: () -> Void
    let onOpenCSVImport: () -> Void

    @State private var preparedExportURL: URL?
    @State private var preparedExportFilename: String?
    @State private var preparedExportRowCount: Int = 0

    private var l10n: L10n { store.l10n }

    var body: some View {
        Section {
            navigationRow(
                symbol: "envelope.open",
                title: l10n.screenPostcardTitle,
                action: onOpenPostcard
            )
            navigationRow(
                symbol: "arrow.triangle.2.circlepath.doc.on.clipboard",
                title: l10n.settingsBackupImportRow,
                action: onOpenBackupImport
            )
            navigationRow(
                symbol: "square.and.arrow.down",
                title: l10n.settingsImportCSVTitle,
                action: onOpenCSVImport
            )
            .accessibilityIdentifier("settings.importCSV")

            if let pollURL = store.caregiverPollURL {
                Link(destination: pollURL) {
                    HStack(spacing: NotebookSpacing.sm) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(l10n.settingsPollRowTitle)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.primaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            Text(l10n.settingsPollRowSubtitle)
                                .font(.caption)
                                .foregroundStyle(palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        Spacer(minLength: NotebookSpacing.xs)
                        Image(systemName: "arrow.up.right")
                            .font(.footnote.weight(.regular))
                            .foregroundStyle(palette.accent)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .listRowBackground(palette.surface)
                .listRowSeparatorTint(palette.border)
            }
        } header: {
            Text(l10n.settingsSharingBackupSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        } footer: {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(
                    l10n.lastBackupStatusText(
                        date: store.preferences.lastBackupExportedAtUtc,
                        timeZone: store.currentTimeZone
                    )
                )
                .font(.caption.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)

                Text(l10n.backupTransferReminder)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
            }
        }

        Section {
            Button {
                Task {
                    if let prepared = await store.prepareCSVExportFile(range: nil) {
                        preparedExportURL = prepared.fileURL
                        preparedExportFilename = prepared.result.filename
                        preparedExportRowCount = prepared.result.rowCount
                    }
                }
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: "tablecells")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.accent)
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    Text(l10n.settingsExportCsvButton)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.accent)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: NotebookSpacing.xs)
                }
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                .contentShape(Rectangle())
            }
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            if let exportURL = preparedExportURL {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text("\(preparedExportFilename ?? "") · \(preparedExportRowCount)")
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)

                    ShareLink(item: exportURL) {
                        Label(l10n.settingsShareCsvButton, systemImage: "square.and.arrow.up")
                            .titleRounded(.subheadline)
                            .foregroundStyle(palette.onAccentText)
                            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                            .padding(.horizontal, NotebookSpacing.md)
                            .padding(.vertical, NotebookSpacing.xs)
                            .background(
                                RoundedRectangle(
                                    cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous
                                )
                                .fill(palette.accent)
                            )
                    }
                    .buttonStyle(.borderless)
                }
                .padding(.vertical, NotebookSpacing.xxs)
                .listRowBackground(palette.surface)
                .listRowSeparatorTint(palette.border)
            }
        } header: {
            Text(l10n.settingsExportSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        } footer: {
            Text(l10n.settingsCsvWarning)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
        }
        .onChange(of: resetRevision) { _, _ in
            preparedExportURL = nil
            preparedExportFilename = nil
            preparedExportRowCount = 0
        }
    }

    private func navigationRow(
        symbol: String,
        title: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            HStack(spacing: NotebookSpacing.sm) {
                Image(systemName: symbol)
                    .font(.subheadline.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.accent)
                    .frame(width: 24)
                    .accessibilityHidden(true)

                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: NotebookSpacing.xs)

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.regular))
                    .foregroundStyle(palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }
}
