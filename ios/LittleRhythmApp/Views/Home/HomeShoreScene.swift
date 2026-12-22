import LittleRhythmCore
import SwiftUI

/// The painted shore behind the open Home (`ADR-043`). It scrolls with the content, its grass lies under the
/// hedgehog's feet and it fades into the paper, so no text below it needs a card. The painting draws once and never
/// moves; by day the greeting plays on a layer of its own over the lake.
private struct HomeShoreScene: View {
    /// The line the hedgehog stands on, from the top of the scrolling content.
    let floor: CGFloat
    /// Where the words above the hedgehog end. The moon shows only below them.
    let wordsEnd: CGFloat
    let width: CGFloat
    let palette: NurseryPalette

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// Inverted colours would turn the painting into a negative, so there the paper stays plain.
    @Environment(\.accessibilityInvertColors) private var invertsColors

    /// The painting stretches this much at most; past it the sides are cropped instead.
    private static let tallest: CGFloat = 1.16
    /// Reaches under the status bar and covers a pull down.
    private static let skyReach: CGFloat = 420
    private static let sky = Color(hex: 0xFBD9CB)

    private var night: Bool { palette.resolvedTheme == .night }
    /// Increase Contrast, and large text at night, which stands on the painting itself.
    private var isFaint: Bool { contrast == .increased || (night && dynamicTypeSize.isAccessibilitySize) }

    var body: some View {
        let height = pictureHeight
        let top = floor - height * ShorePainting.grassLine
        let pictureWidth = max(width * 1.015, height / Self.tallest)
        ZStack(alignment: .top) {
            if !night {
                Self.sky.frame(height: Self.skyReach + max(0, top) + height * 0.5)
                    .mask { fade([(0, 1), (0.72, 1), (1, 0)]) }
                    .offset(y: -Self.skyReach)
            }
            ShorePainting(night: night, showsMoon: top + height * ShorePainting.moonTop > wordsEnd + 4)
                .frame(width: pictureWidth, height: height)
                .offset(x: (pictureWidth - width) * 0.2)  // Keeps the dark trunk beside the widest line of text.
                .frame(width: width, alignment: .trailing).clipped()
                .mask { fade([(night ? 0.02 : 0, 0), (night ? 0.42 : 0.22, 1), (night ? 0.72 : 0.86, 1), (1, 0)]) }
                .opacity(isFaint ? 0.45 : (night ? 0.74 : 1))
                .offset(y: top)
            if !night {
                HomeShoreGreeting().frame(width: width, height: height)
                    .opacity(isFaint ? 0.45 : 1).offset(y: top)
                readingLight
            }
        }
        .frame(width: width, alignment: .top)
        .opacity(invertsColors ? 0 : 1)
    }

    /// At night the painting fades out behind the digits. By day it fills the sky.
    private var pictureHeight: CGFloat {
        night ? width * 1.04 : min(width * 1.34, max(width, floor / ShorePainting.grassLine + 60))
    }

    /// A soft glow of the sky colour behind the readout keeps the digits and small labels readable over blossoms and
    /// hills. It reaches down to the hedgehog's head and past both edges, for larger text and for the widest line.
    private var readingLight: some View {
        ZStack(alignment: .top) {
            fade([(0, 0.78), (0.5, 0.62), (1, 0)], color: Self.sky)
                .frame(height: Self.skyReach + floor * 0.56).offset(y: -Self.skyReach)
            EllipticalGradient(stops: Self.stops([(0, 0.86), (0.5, 0.7), (1, 0)], color: Self.sky))
                .frame(width: width * 1.5, height: max(230, floor - 60)).offset(y: 36)
        }
    }

    private func fade(_ points: [(at: CGFloat, opacity: Double)], color: Color = .black) -> LinearGradient {
        LinearGradient(stops: Self.stops(points, color: color), startPoint: .top, endPoint: .bottom)
    }

    private static func stops(_ points: [(at: CGFloat, opacity: Double)], color: Color) -> [Gradient.Stop] {
        points.map { .init(color: color.opacity($0.opacity), location: $0.at) }
    }
}

/// Where the hedgehog on screen stands and where the words above it end. No hedgehog (largest text) means no scene.
private struct HomeShoreSpots: PreferenceKey {
    var floor: Anchor<CGPoint>?
    var wordsEnd: Anchor<CGPoint>?

    static var defaultValue: HomeShoreSpots { HomeShoreSpots() }
    static func reduce(value: inout HomeShoreSpots, nextValue: () -> HomeShoreSpots) {
        let next = nextValue()
        value = HomeShoreSpots(floor: next.floor ?? value.floor, wordsEnd: next.wordsEnd ?? value.wordsEnd)
    }
}

extension View {
    /// Marks the hedgehog's own floor line; the shore behind Home follows it in the same layout pass.
    func standsOnHomeShore(size: CGFloat) -> some View {
        transformAnchorPreference(
            key: HomeShoreSpots.self,
            value: .unitPoint(UnitPoint(x: 0.5, y: (size * MascotArt.floorY + 4) / (size + 4)))
        ) { $0.floor = $1 }
    }

    /// Marks the edge where the words above the hedgehog end.
    func endsHomeShoreWords(at edge: Anchor<CGPoint>.Source = .bottom) -> some View {
        transformAnchorPreference(key: HomeShoreSpots.self, value: edge) { $0.wordsEnd = $1 }
    }

    func homeShoreBackground(palette: NurseryPalette) -> some View {
        backgroundPreferenceValue(HomeShoreSpots.self, alignment: .top) { spots in
            GeometryReader { proxy in
                if let floor = spots.floor {
                    HomeShoreScene(
                        floor: proxy[floor].y, wordsEnd: spots.wordsEnd.map { proxy[$0].y } ?? 0,
                        width: proxy.size.width, palette: palette)
                }
            }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
    }
}

extension NurseryPalette {
    /// Small labels on the painting: stronger than on paper, so they stay readable over the hills and the blossoms.
    var sceneLabel: Color { primaryText.opacity(resolvedTheme == .day ? 0.94 : 0.88) }

    /// The large digits on the painting. At night they are a warm cream (`FD #32` Q8), in every contrast setting.
    var sceneDigits: Color { resolvedTheme == .night ? Color(hex: 0xEFDDC8) : primaryText }
}
