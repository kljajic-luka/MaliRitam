import LittleRhythmCore
import SwiftUI

/// Calm first-run empty Home card (`Audit v2 #5`, `FD #7`): replaces dashed hero, dashed Danas tiles,
/// and the empty ledger placeholder with a centered hedgehog and one quiet line until the first entry arrives.
struct HomeEmptyStateCard: View {
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var mascotState: MascotState {
        palette.resolvedTheme == .night ? .sleeping : .idle
    }

    var body: some View {
        VStack(alignment: .center, spacing: NotebookSpacing.md) {
            if dynamicTypeSize < .accessibility3 {
                HeroHedgehogSlot(state: mascotState, palette: palette, size: 104)
                    .accessibilityHidden(true)
            }
            Text(l10n.homeEmptyStateMessage)
                .font(.body)
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)
        }
        .padding(.horizontal, NotebookSpacing.lg)
        .padding(.vertical, NotebookSpacing.xl)
        .frame(maxWidth: .infinity)
        .ritamCardSurface(palette: palette, cornerRadius: NotebookSpacing.heroCornerRadius)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.emptyState")
    }
}
