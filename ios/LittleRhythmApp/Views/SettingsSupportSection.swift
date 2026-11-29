import LittleRhythmCore
import SwiftUI

/// Permanent, un-gated "Note to the maker" and App Store review rows at the top of Settings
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
        Section {
            Button(action: onOpenFeedback) {
                rowContent(
                    leadingSymbol: "envelope",
                    title: l10n.settingsFeedbackRowTitle,
                    subtitle: l10n.settingsFeedbackRowSubtitle,
                    trailingSymbol: "chevron.right"
                )
            }
            .accessibilityIdentifier("settings.feedback.row")
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            if let reviewURL = appStoreWriteReviewURL {
                Link(destination: reviewURL) {
                    rowContent(
                        leadingSymbol: "star",
                        title: l10n.settingsRateAppStoreTitle,
                        subtitle: l10n.settingsRateAppStoreSubtitle,
                        trailingSymbol: "arrow.up.right"
                    )
                }
                .accessibilityIdentifier("settings.rateAppStore.row")
                .listRowBackground(palette.surface)
                .listRowSeparatorTint(palette.border)
            }
        } header: {
            Text(l10n.settingsSupportSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        }
    }

    private func rowContent(
        leadingSymbol: String,
        title: String,
        subtitle: String,
        trailingSymbol: String
    ) -> some View {
        HStack(spacing: NotebookSpacing.sm) {
            Image(systemName: leadingSymbol)
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(palette.accent)
                .frame(width: 24)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.leading)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: NotebookSpacing.xs)
            Image(systemName: trailingSymbol)
                .font(.footnote.weight(.regular))
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
        }
        .padding(.vertical, NotebookSpacing.xxs)
        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: .leading)
        .contentShape(Rectangle())
    }
}
