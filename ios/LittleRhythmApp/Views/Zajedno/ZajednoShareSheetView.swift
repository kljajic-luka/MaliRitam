import LittleRhythmCore
import SwiftUI

/// Fallback invite sheet for fake-sync previews/UI tests and non-CloudKit builds;
/// real iOS CloudKit invites present `ZajednoCloudSharingView` (`UICloudSharingController`).
public struct ZajednoShareSheetView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        if dynamicTypeSize < .accessibility3 {
                            MascotView(state: .privacy, palette: palette, size: 72)
                                .accessibilityHidden(true)
                        }

                        Text(l10n.zajednoSharePreviewBody)
                            .font(.subheadline)
                            .foregroundStyle(palette.primaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(l10n.zajednoPrivacyReminder)
                            .calmCaption()
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .nurseryCard(palette: palette)

                    #if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
                    if store.zajedno.isUsingFakeSync {
                        Button {
                            Task {
                                await store.simulateFakePartnerJoinForUITest()
                                dismiss()
                            }
                        } label: {
                            Text(l10n.zajednoSimulatePartnerJoinAction)
                        }
                        .buttonStyle(
                            NurseryPrimaryButtonStyle(
                                backgroundColor: palette.accent,
                                foregroundColor: palette.onAccentText
                            )
                        )
                        .accessibilityIdentifier("zajedno.share.simulateAccept")
                    } else {
                        unavailableNotice
                    }
                    #else
                    unavailableNotice
                    #endif
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.zajednoSharePreviewTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private var unavailableNotice: some View {
        Text(l10n.zajednoShareUnavailableBody)
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)
    }
}
