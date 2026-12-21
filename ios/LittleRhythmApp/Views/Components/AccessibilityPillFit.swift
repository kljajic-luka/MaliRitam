import SwiftUI

private struct PillRoomHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = .infinity
}

extension EnvironmentValues {
    /// How tall the confirmation pill may be. Set and read at the accessibility text sizes only.
    fileprivate var pillRoomHeight: CGFloat {
        get { self[PillRoomHeightKey.self] }
        set { self[PillRoomHeightKey.self] = newValue }
    }
}

/// At the accessibility text sizes the confirmation pill may fill the room from under the header's row of buttons
/// down to the pads, and it rests at the bottom of that room. Other sizes are left alone.
struct AccessibilityPillRoom: ViewModifier {
    /// From the bottom of the screen area up to the pill.
    let clearance: CGFloat
    let isBacked: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    func body(content: Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            GeometryReader { screen in
                let headerButtons = NotebookSpacing.xs + NotebookSpacing.minHitTarget
                let paperEdge = isBacked ? NotebookSpacing.sm : 0
                content
                    .environment(\.pillRoomHeight, screen.size.height - headerButtons - clearance - paperEdge)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottom)
            }
        } else {
            content
        }
    }
}

/// Shows its content in the largest text that fits the pill's room. On a 375 pt phone at AX5 the pads and the tab
/// bar leave so little room that full-size text would push Poništi onto the feeding pad.
struct LargestFittingText<Content: View>: View {
    @ViewBuilder let content: () -> Content

    @Environment(\.pillRoomHeight) private var height

    var body: some View {
        OfferedHeight(height: height) {
            ViewThatFits(in: .vertical) {
                text(upTo: .accessibility5)
                text(upTo: .accessibility4)
                text(upTo: .accessibility3)
                text(upTo: .accessibility2)
                text(upTo: .accessibility1)
                text(upTo: .xxxLarge)
            }
        }
    }

    /// Always as tall as its own content, so a box around it can never be smaller than what is in it.
    private func text(upTo largest: DynamicTypeSize) -> some View {
        content()
            .dynamicTypeSize(...largest)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Offers its one child the same height when it is measured and when it is placed. Without it `ViewThatFits` was
/// offered its own height back, picked a smaller text and left a gap above the pads.
private struct OfferedHeight: Layout {
    let height: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        subviews.first?.sizeThatFits(ProposedViewSize(width: proposal.width, height: height)) ?? .zero
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: height))
    }
}
