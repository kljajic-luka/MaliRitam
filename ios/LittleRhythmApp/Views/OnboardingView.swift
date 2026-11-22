import LittleRhythmCore
import SwiftUI

/// Quiet bedside notebook cover requiring no account, profile setup, or clinical claims.
public struct OnboardingView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isStorageDetailsExpanded: Bool = false

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        titleView
                        languageMenu
                    }
                } else {
                    HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                        titleView
                        Spacer(minLength: NotebookSpacing.xs)
                        languageMenu
                    }
                }

                Text(l10n.onboardingSubtitle)
                    .font(.body)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    Task { await store.completeOnboarding() }
                } label: {
                    Text(l10n.onboardingCta)
                }
                .buttonStyle(
                    NurseryPrimaryButtonStyle(
                        backgroundColor: palette.accent,
                        foregroundColor: palette.onAccentText,
                        minHeight: NotebookSpacing.actionRowMinHeight
                    )
                )

                DisclosureGroup(isExpanded: $isStorageDetailsExpanded) {
                    VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                        Text(l10n.onboardingBulletLocalBody)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        Text(l10n.onboardingBulletSparseBody)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)

                        NotebookHairlineDivider(palette: palette)

                        Text(l10n.healthDisclaimer)
                            .font(.footnote)
                            .foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, NotebookSpacing.sm)
                } label: {
                    Text(l10n.onboardingPrivacyDisclosureTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                }
                .tint(palette.accent)
                .padding(NotebookSpacing.md)
                .notebookLedgerSurface(palette: palette)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.xl)
        }
        .background(palette.background.ignoresSafeArea())
    }

    private var titleView: some View {
        Text(l10n.appName)
            .font(.title2.weight(.semibold))
            .foregroundStyle(palette.primaryText)
            .accessibilityAddTraits(.isHeader)
    }

    private var languageMenu: some View {
        Menu {
            Button("Srpski (latinica)") {
                Task {
                    _ = await store.updatePreferences { $0.preferredLocale = .srLatn }
                }
            }
            Button("English") {
                Task {
                    _ = await store.updatePreferences { $0.preferredLocale = .en }
                }
            }
        } label: {
            Label(
                store.preferences.preferredLocale == .srLatn ? "SR" : "EN",
                systemImage: "globe"
            )
            .font(.subheadline.weight(.medium))
            .foregroundStyle(palette.primaryText)
            .padding(.horizontal, NotebookSpacing.sm)
            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(palette.border, lineWidth: 1)
            )
        }
        .accessibilityLabel(l10n.settingsLanguageLabel)
    }
}
