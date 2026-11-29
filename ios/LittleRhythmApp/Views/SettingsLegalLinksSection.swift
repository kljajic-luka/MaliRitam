import LittleRhythmCore
import SwiftUI

/// Bilingual Privacy Policy and Terms of Use links inside Settings (`maliritam.com`).
public struct SettingsLegalLinksSection: View {
    let l10n: L10n
    let palette: NurseryPalette

    public init(l10n: L10n, palette: NurseryPalette) {
        self.l10n = l10n
        self.palette = palette
    }

    public var body: some View {
        if let privacyURL = LittleRhythmPublicLinks.privacyPolicyURL,
            let termsURL = LittleRhythmPublicLinks.termsOfUseURL
        {
            Section {
                legalLinkRow(title: l10n.settingsPrivacyPolicyLink, destination: privacyURL)
                legalLinkRow(title: l10n.settingsTermsOfUseLink, destination: termsURL)
            } header: {
                Text(l10n.settingsLegalSection)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .textCase(nil)
            }
        }
    }

    private func legalLinkRow(title: String, destination: URL) -> some View {
        Link(destination: destination) {
            HStack(spacing: NotebookSpacing.sm) {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(palette.accent)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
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
