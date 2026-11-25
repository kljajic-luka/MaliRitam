import SwiftUI

/// Gentle, one-time, daytime-only inline feedback card shown below the fold on `HomeView`.
/// Tapping either action dismisses it permanently.
public struct HomeFeedbackPromptCard: View {
    let l10n: L10n
    let palette: NurseryPalette
    let onShareThought: () -> Void
    let onDismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(
        l10n: L10n,
        palette: NurseryPalette,
        onShareThought: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.l10n = l10n
        self.palette = palette
        self.onShareThought = onShareThought
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.homeFeedbackCardTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(l10n.homeFeedbackCardBody)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    shareThoughtButton
                    dismissButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    shareThoughtButton
                    dismissButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
    }

    private var shareThoughtButton: some View {
        Button(action: onShareThought) {
            Text(l10n.homeFeedbackCardOpenAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: true,
                accent: palette.accent
            )
        )
    }

    private var dismissButton: some View {
        Button(action: onDismiss) {
            Text(l10n.homeFeedbackCardDismissAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }
}
