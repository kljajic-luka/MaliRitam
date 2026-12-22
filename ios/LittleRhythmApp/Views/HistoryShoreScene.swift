import SwiftUI

/// A low strip of the painted shore behind the title of Zapisi, with the hedgehog on its grass (`FD #32`, Q7). It draws
/// once and never moves, by day and at night. Accessibility text sizes have a plain title without it.
struct HistoryShoreScene: View {
    let palette: NurseryPalette

    @Environment(\.colorSchemeContrast) private var contrast
    /// Inverted colours would turn the painting into a negative, so there the paper stays plain, as on Home.
    @Environment(\.accessibilityInvertColors) private var invertsColors

    private var night: Bool { palette.resolvedTheme == .night }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let side = width * 1.16
            let grass = proxy.size.height - 14
            let hedgehog: CGFloat = 60
            ZStack(alignment: .topLeading) {
                ShorePainting(night: night, showsMoon: false)
                    .frame(width: side, height: side)
                    .offset(x: width - side, y: grass - side * 0.9)
                    .frame(width: width, height: proxy.size.height, alignment: .topLeading).clipped()
                    .overlay {
                        // Keeps the title readable over the water.
                        LinearGradient(
                            colors: [palette.background.opacity(0.82), palette.background.opacity(0)],
                            startPoint: .leading, endPoint: UnitPoint(x: 0.62, y: 0.5))
                    }
                    .mask {
                        LinearGradient(
                            stops: [.init(color: .black, location: 0.62), .init(color: .clear, location: 1)],
                            startPoint: .top, endPoint: .bottom)
                    }
                    .compositingGroup().opacity(contrast == .increased ? 0.4 : (night ? 0.74 : 0.95))
                Image(decorative: MascotArt.rig(night ? "sleep" : "idle", night: night)).resizable().scaledToFit()
                    .frame(width: hedgehog, height: hedgehog)
                    .saturation(night ? 0.85 : 1).colorMultiply(Color(white: night ? 0.78 : 1))
                    // Left of the two header buttons.
                    .position(x: width - 174, y: grass - hedgehog * (MascotArt.floorY - 0.5))
            }
        }
        .opacity(invertsColors ? 0 : 1)
        .allowsHitTesting(false).accessibilityHidden(true)
    }
}
