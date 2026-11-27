import LittleRhythmCore
import SwiftUI

private struct MascotFallback {
    let symbol: String
    let fill: Color
    let ink: Color
    init(_ symbol: String, _ fill: Color, _ ink: Color) {
        self.symbol = symbol
        self.fill = fill
        self.ink = ink
    }
}

/// Named states for the curated gouache hedgehog 02 mascot (`design/mascot/README.md`).
public enum MascotState: String, CaseIterable, Hashable, Sendable {
    case idle, wave, privacy, sleeping, searching, reading, resting

    fileprivate func fallback(in palette: NurseryPalette) -> MascotFallback {
        switch self {
        case .idle: return MascotFallback("sparkles", palette.elevatedSurface, palette.secondaryText)
        case .wave: return MascotFallback("hand.wave.fill", palette.tintFeed, palette.tintFeedInk)
        case .privacy: return MascotFallback("lock.shield.fill", palette.elevatedSurface, palette.accent)
        case .sleeping: return MascotFallback("moon.zzz.fill", palette.tintSleep, palette.tintSleepInk)
        case .searching: return MascotFallback("magnifyingglass", palette.elevatedSurface, palette.secondaryText)
        case .reading: return MascotFallback("book.closed.fill", palette.tintDiaper, palette.tintDiaperInk)
        case .resting: return MascotFallback("moon.stars.fill", palette.tintSleep, palette.tintSleepInk)
        }
    }
}

private struct MascotWaveValues {
    var rotationDegrees = 0.0
    var scale = 1.0
    var verticalOffset: CGFloat = 0
}

/// Zero-SDK SwiftUI-animated gouache hedgehog 02 view (`ADR-024`).
/// Respects Night Calm (`21:00–07:00`), Reduce Motion, off-screen task cancellation, and `.accessibilityHidden(true)`.
public struct MascotView: View {
    public let state: MascotState
    public let palette: NurseryPalette
    public let size: CGFloat
    public let suppressContinuousMotion: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @State private var isBlinking = false
    @State private var hasPlayedWave = false
    @State private var waveTrigger = 0

    public init(
        state: MascotState, palette: NurseryPalette, size: CGFloat = 120, suppressContinuousMotion: Bool = false
    ) {
        self.state = state
        self.palette = palette
        self.size = size
        self.suppressContinuousMotion = suppressContinuousMotion
    }

    private var themeSuffix: String { palette.resolvedTheme == .night ? "night" : "day" }
    private var primaryAssetName: String { "mascot_\(state.rawValue)_\(themeSuffix)" }
    private var blinkAssetName: String { "mascot_blink_\(themeSuffix)" }
    private var primaryAssetBundle: Bundle? { AppAssetLookup.bundleContaining(named: primaryAssetName) }
    private var blinkAssetBundle: Bundle? {
        state == .idle ? AppAssetLookup.bundleContaining(named: blinkAssetName) : nil
    }
    private var hasPrimaryAsset: Bool { primaryAssetBundle != nil }
    private var hasBlinkAsset: Bool { blinkAssetBundle != nil }
    private var resolvedIdle: ResolvedMotion { MotionResolver.resolve(.idle, reduceMotion: reduceMotion, clock: clock) }
    private var allowsBreathe: Bool {
        state != .wave && resolvedIdle.allowsIdleBreathe && !suppressContinuousMotion && hasPrimaryAsset
    }
    private var allowsBlink: Bool {
        state == .idle && resolvedIdle.allowsIdleBlink && !suppressContinuousMotion && hasPrimaryAsset && hasBlinkAsset
    }
    private var allowsWave: Bool { state == .wave && !reduceMotion && !resolvedIdle.isNightCalm && hasPrimaryAsset }

    public var body: some View {
        ZStack {
            animatedArtwork
            if state == .sleeping && hasPrimaryAsset {
                SleepingDriftDots(
                    size: size, palette: palette, isAnimated: allowsBreathe, animation: resolvedIdle.animation
                )
            }
        }
        .frame(width: size, height: size).allowsHitTesting(false).accessibilityHidden(true)
        .onAppear {
            if allowsWave && !hasPlayedWave {
                hasPlayedWave = true
                waveTrigger += 1
            }
        }
        .task(id: "\(state.rawValue)-\(themeSuffix)-\(allowsBlink)") { await runBlinkLoop() }
    }

    @ViewBuilder
    private var animatedArtwork: some View {
        if state == .wave {
            artworkLayers.keyframeAnimator(initialValue: MascotWaveValues(), trigger: waveTrigger) { content, value in
                content.scaleEffect(value.scale)
                    .rotationEffect(.degrees(value.rotationDegrees), anchor: .bottom)
                    .offset(y: value.verticalOffset)
            } keyframes: { _ in
                KeyframeTrack(\.rotationDegrees) {
                    CubicKeyframe(-4.5, duration: 0.24)
                    CubicKeyframe(4.5, duration: 0.28)
                    CubicKeyframe(-2.5, duration: 0.24)
                    CubicKeyframe(1.0, duration: 0.18)
                    CubicKeyframe(0.0, duration: 0.18)
                }
                KeyframeTrack(\.scale) {
                    CubicKeyframe(1.03, duration: 0.28)
                    CubicKeyframe(1.0, duration: 0.84)
                }
                KeyframeTrack(\.verticalOffset) {
                    CubicKeyframe(-3.0, duration: 0.28)
                    CubicKeyframe(0.0, duration: 0.84)
                }
            }
        } else if allowsBreathe {
            artworkLayers.phaseAnimator([false, true]) { content, expanded in
                content.scaleEffect(expanded ? resolvedIdle.idleBreatheMaxScale : 1.0, anchor: .bottom)
            } animation: { _ in
                resolvedIdle.animation
            }
        } else {
            artworkLayers
        }
    }

    @ViewBuilder
    private var artworkLayers: some View {
        if let primaryAssetBundle {
            ZStack {
                Image(decorative: primaryAssetName, bundle: primaryAssetBundle)
                    .resizable()
                    .scaledToFit()
                    .accessibilityHidden(true)
                if let blinkAssetBundle {
                    Image(decorative: blinkAssetName, bundle: blinkAssetBundle)
                        .resizable()
                        .scaledToFit()
                        .opacity(isBlinking ? 1.0 : 0.0)
                        .animation(.easeInOut(duration: 0.12), value: isBlinking)
                        .accessibilityHidden(true)
                }
            }
        } else {
            let fallback = state.fallback(in: palette)
            ZStack {
                Circle().fill(fallback.fill)
                Image(systemName: fallback.symbol).font(.title3.weight(.regular)).symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(fallback.ink)
                    .accessibilityHidden(true)
            }
        }
    }

    private func runBlinkLoop() async {
        defer { isBlinking = false }
        guard allowsBlink else { return }
        while !Task.isCancelled {
            try? await Task.sleep(for: .milliseconds(Int.random(in: 4_000...7_000)))
            guard !Task.isCancelled else { return }
            isBlinking = true
            try? await Task.sleep(for: .milliseconds(160))
            guard !Task.isCancelled else { return }
            isBlinking = false
        }
    }
}

private struct DriftDotSpec {
    let scale: CGFloat
    let offsetX: CGFloat
    let offsetY: CGFloat
}

private struct SleepingDriftDots: View {
    let size: CGFloat
    let palette: NurseryPalette
    let isAnimated: Bool
    let animation: Animation?

    private static let specs: [DriftDotSpec] = [
        DriftDotSpec(scale: 0.032, offsetX: -0.07, offsetY: 0.09),
        DriftDotSpec(scale: 0.044, offsetX: -0.02, offsetY: 0.03),
        DriftDotSpec(scale: 0.056, offsetX: 0.03, offsetY: -0.04),
    ]

    var body: some View {
        let dotColor = palette.resolvedTheme == .night ? palette.tintSleepInk : palette.secondaryText
        if isAnimated {
            dotsCluster(color: dotColor).phaseAnimator([false, true]) { content, lifted in
                content.offset(x: lifted ? size * 0.025 : 0, y: lifted ? -size * 0.055 : 0)
                    .opacity(lifted ? 0.62 : 0.24)
            } animation: { _ in
                animation
            }
        } else {
            dotsCluster(color: dotColor).opacity(0.32)
        }
    }

    private func dotsCluster(color: Color) -> some View {
        ZStack(alignment: .topTrailing) {
            Color.clear
            ZStack {
                ForEach(0..<Self.specs.count, id: \.self) { index in
                    let spec = Self.specs[index]
                    let diameter = max(3, size * spec.scale)
                    Circle().fill(color).frame(width: diameter, height: diameter)
                        .offset(x: size * spec.offsetX, y: size * spec.offsetY)
                }
            }
            .padding([.top, .trailing], size * 0.08)
        }
    }
}
