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
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsLegalSection)
                .titleRounded(.subheadline)
                .foregroundStyle(palette.secondaryText)

            if let privacyURL = LittleRhythmPublicLinks.privacyPolicyURL,
                let termsURL = LittleRhythmPublicLinks.termsOfUseURL
            {
                VStack(spacing: 0) {
                    legalLinkRow(title: l10n.settingsPrivacyPolicyLink, destination: privacyURL)
                    NotebookHairlineDivider(palette: palette)
                    legalLinkRow(title: l10n.settingsTermsOfUseLink, destination: termsURL)
                }
                .notebookLedgerSurface(palette: palette)
            }
        }
    }

    private func legalLinkRow(title: String, destination: URL) -> some View {
        NightSafeLink(url: destination, title: title, palette: palette, l10n: l10n) {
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
            .padding(.horizontal, NotebookSpacing.md)
            .padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
    }
}
