import LittleRhythmCore
import SwiftUI

/// Plays an R4b clip (V3 curl / V4 wake) at 12 fps on the rig canvas (`design/mascot/build1/README.md` → *Clip contract*).
/// Frames are loaded one at a time by name (asset-catalog cache, purgeable), so nothing is held after the clip.
/// The first and last 160 ms crossfade from / to the matching still, easing the curled ball's size, and the player
/// always ends on the end still before calling `onFinish`.
struct MascotClipPlayer: View {
    let clip: MascotClip
    let night: Bool
    let size: CGFloat
    let onFinish: () -> Void

    @State private var startDate = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let playhead = MascotClipPlayhead.at(clip, elapsed: context.date.timeIntervalSince(startDate))
            ZStack {
                if let name = clip.frameName(index: playhead.frameIndex, night: night) {
                    Image(decorative: name).resizable().scaledToFit().frame(width: size, height: size)
                        .scaleEffect(
                            playhead.frameMatch.scale,
                            anchor: UnitPoint(x: playhead.frameMatch.anchorX, y: playhead.frameMatch.anchorY)
                        )
                        .offset(x: playhead.frameMatch.offsetX * size, y: playhead.frameMatch.offsetY * size)
                }
                stillImage(playhead.stillIsEnd ? clip.endStill : clip.startStill)
                    .opacity(playhead.stillOpacity)
            }
        }
        .frame(width: size, height: size)
        .task {
            startDate = Date()
            try? await Task.sleep(for: .seconds(clip.durationSeconds))
            guard !Task.isCancelled else { return }
            onFinish()
        }
    }

    private func stillImage(_ mood: MascotMood) -> some View {
        let part = mood == .sleeping ? "sleep" : "idle"
        return Image(decorative: MascotArt.rig(part, night: night)).resizable().scaledToFit()
            .frame(width: size, height: size)
    }

    /// `false` if the clip's frames are missing (previews, trimmed builds): callers fall back to the rig.
    static func isAvailable(_ clip: MascotClip, night: Bool) -> Bool {
        guard let first = clip.frameName(index: 0, night: night),
            let last = clip.frameName(index: clip.frameCount - 1, night: night)
        else { return false }
        return MascotArt.exists(first) && MascotArt.exists(last)
    }
}
