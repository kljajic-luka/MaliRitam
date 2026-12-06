import LittleRhythmCore
import SwiftUI

/// Permanent, un-gated support and App Store review rows at the top of Settings
/// (Guidelines 5.6.1, 3.2.2, 5.6.3 — zero sentiment gating; review row hides cleanly
/// until a numeric App Store ID is configured so TestFlight never shows a dead link).
public struct SettingsSupportSection: View {
    let l10n: L10n
    let palette: NurseryPalette
    let appStoreWriteReviewURL: URL?
    let onOpenFeedback: () -> Void

    public init(
        l10n: L10n,
        palette: NurseryPalette,
        appStoreWriteReviewURL: URL?,
        onOpenFeedback: @escaping () -> Void
    ) {
        self.l10n = l10n
        self.palette = palette
        self.appStoreWriteReviewURL = appStoreWriteReviewURL
        self.onOpenFeedback = onOpenFeedback
    }

    public var body: some View {
        VStack(spacing: 0) {
            Button(action: onOpenFeedback) {
                rowContent(
                    title: l10n.settingsFeedbackRowTitle,
                    subtitle: l10n.settingsFeedbackRowSubtitle,
                    trailingSymbol: "chevron.forward"
                )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("settings.feedback.row")

            if let reviewURL = appStoreWriteReviewURL {
                NotebookHairlineDivider(palette: palette)

                Link(destination: reviewURL) {
                    rowContent(
                        title: l10n.settingsRateAppStoreTitle,
                        subtitle: l10n.settingsRateAppStoreSubtitle,
                        trailingSymbol: "arrow.up.right"
                    )
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityIdentifier("settings.rateAppStore.row")
            }
        }
        .notebookLedgerSurface(palette: palette)
    }

    private func rowContent(
        title: String,
        subtitle: String,
        trailingSymbol: String
    ) -> some View {
        HStack(spacing: NotebookSpacing.sm) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: NotebookSpacing.xs)
            let isChevron = trailingSymbol == "chevron.forward"
            Image(systemName: trailingSymbol)
                .font(.footnote.weight(isChevron ? .semibold : .regular))
                .foregroundStyle(isChevron ? palette.secondaryText : palette.accent)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.sm)
        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: .leading)
        .contentShape(Rectangle())
    }
}
