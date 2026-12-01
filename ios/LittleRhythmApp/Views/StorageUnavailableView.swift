import LittleRhythmCore
import SwiftUI

/// Calm, write-blocking recovery screen shown when persistent on-disk SQLite storage
/// cannot be opened or migrated. Preserves existing on-disk files untouched while
/// offering one-tap retry and zero-PII diagnostic sharing.
public struct StorageUnavailableView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @State private var isRetrying: Bool = false
    @State private var preparedDiagnosticsBundle: String?

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }

    public var body: some View {
        ScrollView {
            VStack(spacing: NotebookSpacing.lg) {
                MascotView(state: .resting, palette: palette, size: 88)
                    .padding(.top, NotebookSpacing.xl)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                    Text(l10n.storageUnavailableTitle)
                        .titleRounded(.title2, weight: .semibold)
                        .foregroundStyle(palette.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)

                    Text(l10n.storageUnavailableBody)
                        .font(.body)
                        .foregroundStyle(palette.primaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(l10n.storageUnavailableGuidance)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    if let errorMessage = store.lastErrorMessage, !errorMessage.isEmpty {
                        Text(errorMessage)
                            .font(.footnote)
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(NotebookSpacing.sm)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(
                                RoundedRectangle(
                                    cornerRadius: NotebookSpacing.controlCornerRadius,
                                    style: .continuous
                                )
                                .fill(palette.elevatedSurface)
                            )
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .nurseryCard(palette: palette)

                VStack(spacing: NotebookSpacing.sm) {
                    Button {
                        Task { await retryConnection() }
                    } label: {
                        HStack(spacing: NotebookSpacing.xs) {
                            if isRetrying {
                                ProgressView()
                                    .tint(palette.onAccentText)
                            }
                            Text(l10n.storageUnavailableRetryAction)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .disabled(isRetrying)
                    .accessibilityIdentifier("storage.unavailable.retry")
                    .accessibilityHint(l10n.storageUnavailableRetryHint)

                    if let preparedDiagnosticsBundle {
                        ShareLink(item: preparedDiagnosticsBundle) {
                            Text(l10n.storageUnavailableShareDiagnosticsAction)
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(
                            NotebookSecondaryActionRowStyle(
                                palette: palette,
                                minHeight: NotebookSpacing.actionRowMinHeight,
                                foregroundColor: palette.accent
                            )
                        )
                        .accessibilityIdentifier("storage.unavailable.shareDiagnostics")
                        .accessibilityHint(l10n.storageUnavailableShareDiagnosticsHint)
                    } else {
                        Button {
                        } label: {
                            HStack(spacing: NotebookSpacing.xs) {
                                ProgressView()
                                Text(l10n.diagnosticsPreparingBundle)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(
                            NotebookSecondaryActionRowStyle(
                                palette: palette,
                                minHeight: NotebookSpacing.actionRowMinHeight,
                                foregroundColor: palette.accent
                            )
                        )
                        .disabled(true)
                        .accessibilityIdentifier("storage.unavailable.shareDiagnostics")
                        .accessibilityHint(l10n.storageUnavailableShareDiagnosticsHint)
                    }
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.bottom, NotebookSpacing.xl)
            .frame(maxWidth: .infinity)
        }
        .background(palette.background.ignoresSafeArea())
        .accessibilityIdentifier("storage.unavailable.screen")
        .task {
            preparedDiagnosticsBundle = await store.prepareZeroPIIDiagnosticBundle()
        }
    }

    private func retryConnection() async {
        guard !isRetrying else { return }
        isRetrying = true
        defer { isRetrying = false }
        let reconnected = await store.retryPersistentStorageConnection()
        if !reconnected {
            preparedDiagnosticsBundle = await store.prepareZeroPIIDiagnosticBundle()
        }
    }
}
