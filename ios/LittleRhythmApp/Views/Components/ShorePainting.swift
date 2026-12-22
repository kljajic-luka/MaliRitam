import SwiftUI

/// The blossom shore (`FD #32`, Q7), painted once by day and once at night. Home stands the hedgehog on its grass, and
/// other screens can crop the same picture. One still image: no timer, no motion, nothing for VoiceOver.
struct ShorePainting: View {
    let night: Bool
    /// The night moon is a picture of its own, so a screen can leave it out where words stand in its place.
    var showsMoon = true

    /// Share of the painting's height where a small animal stands on the grass.
    static let grassLine: CGFloat = 0.915
    /// The upper tip of the moon, as a share of the painting's height.
    static let moonTop: CGFloat = 0.414

    var body: some View {
        Image(decorative: night ? "scene_shore_night" : "scene_shore_day").resizable().interpolation(.high)
            .overlay {
                if night, showsMoon {
                    GeometryReader { proxy in
                        Image(decorative: "scene_shore_moon").resizable().interpolation(.high)
                            .frame(width: proxy.size.width * 0.092, height: proxy.size.height * 0.092)
                            .position(x: proxy.size.width * 0.522, y: proxy.size.height * 0.439)
                    }
                }
            }
    }
}
