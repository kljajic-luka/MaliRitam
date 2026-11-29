import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Native grouped Diagnostics, Anonymous Summary & Medical Help section inside Settings.
struct SettingsDiagnosticsHelpSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let resetRevision: Int
    let onOpenAnonymousSummary: () -> Void

    @State private var diagnosticBundleText: String?
    @State private var copiedDiagnostics: Bool = false
    @State private var copyResetTask: Task<Void, Never>?

    private var l10n: L10n { store.l10n }

    var body: some View {
        Section {
            Button(action: onOpenAnonymousSummary) {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: "doc.on.doc")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.accent)
                        .frame(width: 24)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(l10n.settingsAnonymousSummaryRowTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                            .multilineTextAlignment(.leading)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                        Text(l10n.settingsAnonymousSummaryRowSubtitle)
                            .font(.caption)
                            .foregroundStyle(palette.secondaryText)
                            .multilineTextAlignment(.leading)
                            .lineLimit(nil)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: NotebookSpacing.xs)

                    Image(systemName: "chevron.right")
                        .font(.footnote.weight(.regular))
                        .foregroundStyle(palette.secondaryText)
                        .accessibilityHidden(true)
                }
                .padding(.vertical, NotebookSpacing.xxs)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: .leading)
                .contentShape(Rectangle())
            }
            .accessibilityIdentifier("settings.anonymousSummary.row")
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            Button {
                diagnosticBundleText = store.buildZeroPIIDiagnosticBundle()
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: "wrench.and.screwdriver")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.accent)
                        .frame(width: 24)
                        .accessibilityHidden(true)
                    Text(l10n.settingsPrepareDiagnosticsAction)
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

            if let bundle = diagnosticBundleText {
                diagnosticsPreviewRow(bundle)
                copyDiagnosticsRow(bundle)
                shareDiagnosticsRow(bundle)
            }

            if let haloURL = URL(string: "https://www.halobeba.rs/") {
                externalHelpRow(title: l10n.settingsHaloBebaLinkTitle, destination: haloURL)
            }

            if let aapURL = URL(string: "https://www.aap.org/") {
                externalHelpRow(title: "American Academy of Pediatrics (AAP)", destination: aapURL)
            }
        } header: {
            Text(l10n.settingsDiagnosticsSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        } footer: {
            Text(l10n.healthDisclaimer)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
        }
        .onChange(of: resetRevision) { _, _ in
            diagnosticBundleText = nil
        }
        .onDisappear {
            copyResetTask?.cancel()
            copyResetTask = nil
        }
    }

    private func diagnosticsPreviewRow(_ bundle: String) -> some View {
        Text(bundle)
            .font(.caption.monospaced())
            .foregroundStyle(palette.secondaryText)
            .textSelection(.enabled)
            .padding(NotebookSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .fill(palette.elevatedSurface)
            )
            .padding(.vertical, NotebookSpacing.xxs)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)
    }

    private func copyDiagnosticsRow(_ bundle: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = bundle
            #endif
            copiedDiagnostics = true
            copyResetTask?.cancel()
            copyResetTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                copiedDiagnostics = false
            }
        } label: {
            Label(
                copiedDiagnostics ? l10n.commonCopiedConfirmation : l10n.commonCopyAction,
                systemImage: copiedDiagnostics ? "checkmark" : "doc.on.doc"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.accent)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private func shareDiagnosticsRow(_ bundle: String) -> some View {
        ShareLink(item: bundle) {
            Label(l10n.settingsShareDiagnosticsAction, systemImage: "square.and.arrow.up")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                .contentShape(Rectangle())
        }
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private func externalHelpRow(title: String, destination: URL) -> some View {
        Link(destination: destination) {
            HStack(spacing: NotebookSpacing.sm) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(palette.accent)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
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
}
