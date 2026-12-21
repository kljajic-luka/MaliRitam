import LittleRhythmCore
import SwiftUI

/// Calm first-run empty Home (`Audit v2 #5`, `FD #7`, opened by `FD #32` / `ADR-043`): quiet guidance directly on
/// the scene with a large hedgehog below it, in the same frame as the populated hero. No card surface.
struct HomeEmptyState: View {
    let l10n: L10n
    let palette: NurseryPalette
    var showFeedPadHint: Bool = false
    var mascotNamespace: Namespace.ID?

    private var mascotState: MascotState {
        palette.resolvedTheme == .night ? .sleeping : .idle
    }

    var body: some View {
        HomeOpenHeroFrame {
            VStack(spacing: NotebookSpacing.xs) {
                Text(l10n.homeEmptyStateMessage)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                if showFeedPadHint {
                    Text(l10n.homeFeedPadHint)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("home.feedPadHint")
                }
            }
            .padding(.top, NotebookSpacing.md)
        } hedgehog: {
            let slot = HeroHedgehogSlot(
                state: mascotState, palette: palette, size: HomeOpenHeroMetrics.emptyHedgehogSize)
            if let mascotNamespace {
                slot.matchedGeometryEffect(id: "sharedLaunchMascot", in: mascotNamespace)
            } else {
                slot
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.emptyState")
    }
}
