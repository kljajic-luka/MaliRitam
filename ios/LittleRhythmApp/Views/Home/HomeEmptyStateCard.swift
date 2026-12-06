import LittleRhythmCore
import SwiftUI

/// Calm first-run empty Home card (`Audit v2 #5`, `FD #7`, `UX appeal Item 4`): replaces dashed hero,
/// dashed Danas tiles, companion clutter, and the floating pad hint with a centered hedgehog and quiet guidance.
struct HomeEmptyStateCard: View {
    let l10n: L10n
    let palette: NurseryPalette
    var showFeedPadHint: Bool = false
    var mascotNamespace: Namespace.ID?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var mascotState: MascotState {
        palette.resolvedTheme == .night ? .sleeping : .idle
    }

    var body: some View {
        VStack(alignment: .center, spacing: NotebookSpacing.md) {
            if dynamicTypeSize < .accessibility3 {
                if let mascotNamespace {
                    HeroHedgehogSlot(state: mascotState, palette: palette, size: 104)
                        .matchedGeometryEffect(id: "sharedLaunchMascot", in: mascotNamespace)
                        .accessibilityHidden(true)
                } else {
                    HeroHedgehogSlot(state: mascotState, palette: palette, size: 104)
                        .accessibilityHidden(true)
                }
            }
            VStack(alignment: .center, spacing: NotebookSpacing.xs) {
                Text(l10n.homeEmptyStateMessage)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                if showFeedPadHint {
                    Text(l10n.homeFeedPadHint)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity)
                        .accessibilityIdentifier("home.feedPadHint")
                }
            }
        }
        .padding(.horizontal, NotebookSpacing.lg)
        .padding(.vertical, NotebookSpacing.xl)
        .frame(maxWidth: .infinity)
        .ritamCardSurface(palette: palette, cornerRadius: NotebookSpacing.heroCornerRadius)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.emptyState")
    }
}
