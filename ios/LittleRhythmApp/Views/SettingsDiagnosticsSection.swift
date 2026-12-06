import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Extracted diagnostics, medical disclaimer, and external pediatric links section for Settings.
struct SettingsDiagnosticsSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    @Binding var diagnosticBundleText: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isPreparingDiagnostics = false
    @State private var copiedDiagnostics = false

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsDiagnosticsSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Button {
                    guard !isPreparingDiagnostics else { return }
                    isPreparingDiagnostics = true
                    Task {
                        diagnosticBundleText = await store.prepareZeroPIIDiagnosticBundle()
                        isPreparingDiagnostics = false
                    }
                } label: {
                    HStack(spacing: NotebookSpacing.xs) {
                        if isPreparingDiagnostics { ProgressView().tint(palette.accent) }
                        Text(l10n.settingsPrepareDiagnosticsButton)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .disabled(isPreparingDiagnostics)
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette, minHeight: NotebookSpacing.actionRowMinHeight, foregroundColor: palette.accent
                    )
                )

                if let bundle = diagnosticBundleText {
                    ScrollView {
                        Text(bundle)
                            .calmCaption(design: .monospaced)
                            .foregroundStyle(palette.secondaryText)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 260)
                    .padding(NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )

                    let actionsLayout =
                        dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
                        : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
                    actionsLayout {
                        copyDiagnosticsButton(bundle)
                        ShareLink(item: bundle) {
                            Text(l10n.settingsShareDiagnosticsAction).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: true, accent: palette.accent))
                    }
                }

                Text(l10n.healthDisclaimer)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .padding(NotebookSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .fixedSize(horizontal: false, vertical: true)

                externalResourceRow(urlString: "https://www.halobeba.rs/", title: l10n.settingsHaloBebaTitle)
                externalResourceRow(urlString: "https://www.aap.org/", title: "American Academy of Pediatrics (AAP)")
            }
            .nurseryCard(palette: palette)
        }
    }

    @ViewBuilder
    private func externalResourceRow(urlString: String, title: String) -> some View {
        if let url = URL(string: urlString) {
            NightSafeLink(url: url, title: title, palette: palette, l10n: l10n) {
                HStack {
                    Text(title).font(.subheadline.weight(.medium)).foregroundStyle(palette.accent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.footnote.weight(.regular))
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: NotebookSpacing.minHitTarget)
            }
        }
    }

    private func copyDiagnosticsButton(_ bundle: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = bundle
            #endif
            copiedDiagnostics = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                copiedDiagnostics = false
            }
        } label: {
            Text(copiedDiagnostics ? l10n.settingsCopiedAction : l10n.settingsCopyAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
    }
}
