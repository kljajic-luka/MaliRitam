import Combine
import LittleRhythmCore
import SwiftUI

/// Named hedgehog states used by call sites; mapped onto Build #1 rig, sleep still and pose stills.
public enum MascotState: String, CaseIterable, Hashable, Sendable {
    case idle, wave, privacy, sleeping, searching, reading, resting
}

/// One-shot Spec §7 moments: V3 curl / V4 wake clips, the rig witness, and the R8 wave pose.
public enum MascotMoment: String, Hashable, Sendable {
    case curl, wake, witness, wave
}

@MainActor private enum MascotMomentLedger {
    static var played: Set<String> = []
    /// Monotonic uptime of the last witness, so a burst of logs gets one nod (`MascotDirector.witnessBurstSeconds`).
    static var lastWitnessUptime: TimeInterval?
    static func hasPlayed(_ key: String) -> Bool { played.contains(key) }
    static func record(_ key: String) {
        if played.count > 64 { played.removeAll() }
        played.insert(key)
    }
}

private struct ActiveMascotClip: Equatable {
    let clip: MascotClip
    let night: Bool
}

/// Build #1 hedgehog engine view (`ADR-034`, Spec §7): living rig with belly warp, blink and ears, R4b clips,
/// pose stills, and tap / witness reactions. Pauses offscreen, in the background, in Low Power Mode and under
/// Reduce Motion; never hit-testable (the Home hero wraps it in its own tap target) and hidden from VoiceOver.
public struct MascotView: View {
    public let state: MascotState
    public let palette: NurseryPalette
    public let size: CGFloat
    public let suppressContinuousMotion: Bool
    public let moment: MascotMoment?
    /// Unique per occurrence (event or draft id). A key plays at most once per app run.
    public let momentKey: String?
    public let tapCount: Int
    /// Called only when a moment actually plays (e.g. Home records the morning wave as done).
    public let onMomentPlayed: ((MascotMoment) -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Environment(\.scenePhase) private var scenePhase
    @State private var driver: MascotRigDriver?
    @State private var isOnScreen = false
    @State private var isScrolledIntoView = true
    @State private var isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var activeClip: ActiveMascotClip?
    @State private var isWaving = false
    @State private var isReacting = false
    @State private var reactionTask: Task<Void, Never>?
    @State private var waveTask: Task<Void, Never>?

    public init(
        state: MascotState, palette: NurseryPalette, size: CGFloat = 120, suppressContinuousMotion: Bool = false,
        moment: MascotMoment? = nil, momentKey: String? = nil, tapCount: Int = 0,
        onMomentPlayed: ((MascotMoment) -> Void)? = nil
    ) {
        self.state = state
        self.palette = palette
        self.size = size
        self.suppressContinuousMotion = suppressContinuousMotion
        self.moment = moment
        self.momentKey = momentKey
        self.tapCount = tapCount
        self.onMomentPlayed = onMomentPlayed
    }

    private var night: Bool { palette.resolvedTheme == .night }
    private var conditions: MascotConditions {
        MascotConditions(
            isNightCalm: night || MotionResolver.isNightCalm(clock: clock), reduceMotion: reduceMotion,
            isVisible: isOnScreen && isScrolledIntoView && scenePhase == .active, isLowPower: isLowPower,
            suppressContinuous: suppressContinuousMotion
        )
    }

    /// Moments are decided as the view appears, before `onAppear` marks it on screen.
    private var momentConditions: MascotConditions {
        var value = conditions
        value.isVisible = scenePhase == .active
        return value
    }

    private var mood: MascotMood {
        if isWaving { return .wave }
        switch state {
        case .idle: return .idle
        case .sleeping, .resting: return .sleeping
        case .wave: return conditions.isNightCalm ? .idle : .wave
        case .reading, .searching: return .reader
        case .privacy: return .shelter
        }
    }

    private var policy: MascotRigPolicy { MascotDirector.policy(for: mood, conditions: conditions) }
    private var runsTimeline: Bool {
        !conditions.isPaused && (policy.isAnimated || (isReacting && mood == .idle))
    }

    public var body: some View {
        ZStack {
            if let activeClip {
                MascotClipPlayer(clip: activeClip.clip, night: activeClip.night, size: size) { self.activeClip = nil }
            } else if MascotArt.exists(MascotArt.rig("base", night: night)) {
                living.id(mood).transition(.opacity)
            } else {
                Circle().fill(palette.elevatedSurface)
            }
            if mood == .sleeping && policy.showsDriftDots && activeClip == nil {
                SleepingDriftDots(size: size, palette: palette, isAnimated: policy.isAnimated)
            }
        }
        .animation(.easeOut(duration: MascotDirector.crossfadeSeconds), value: mood)
        .frame(width: size, height: size).allowsHitTesting(false).accessibilityHidden(true)
        .accessibilityIgnoresInvertColors(true)
        .onAppear { isOnScreen = true }
        .mascotScrollVisibility($isScrolledIntoView)
        .onDisappear {
            isOnScreen = false
            reactionTask?.cancel()
            waveTask?.cancel()
            isReacting = false
            isWaving = false
            activeClip = nil
        }
        .onReceive(
            NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange).receive(on: DispatchQueue.main)
        ) { _ in isLowPower = ProcessInfo.processInfo.isLowPowerModeEnabled }
        .onChange(of: policy, initial: true) { _, newPolicy in
            if let driver { driver.update(policy: newPolicy) } else { driver = MascotRigDriver(policy: newPolicy) }
        }
        .onChange(of: momentKey, initial: true) { _, _ in play(moment) }
        .onChange(of: tapCount) { _, _ in tap() }
    }

    private var living: some View {
        TimelineView(.animation(minimumInterval: 1.0 / policy.maxFrameRate, paused: !runsTimeline)) { context in
            let frame = (runsTimeline ? driver?.sample(context.date) : nil) ?? MascotRigFrame()
            switch mood {
            case .idle, .witness, .tap:
                if runsTimeline {
                    MascotRigLayers(frame: frame, night: night, size: size)
                } else {
                    MascotBreathingStill(
                        imageName: MascotArt.rig("idle", night: night), swell: 0, sleeping: false, size: size)
                }
            case .sleeping:
                MascotBreathingStill(
                    imageName: MascotArt.rig("sleep", night: night), swell: frame.bellySwell, sleeping: true, size: size
                )
            case .reader, .shelter, .wave:
                poseStill(frame: frame)
            }
        }
    }

    private func poseStill(frame: MascotRigFrame) -> some View {
        let name = mood == .reader ? "reader" : (mood == .shelter ? "shelter" : "wave")
        return MascotBreathingStill(
            imageName: MascotArt.pose(name, night: night), swell: frame.bellySwell, sleeping: false, size: size
        )
        .modifier(MascotWavePoseModifier(canPlay: mood == .wave && !conditions.isPaused))
    }

    private func play(_ moment: MascotMoment?) {
        guard let moment, let momentKey else { return }
        let key = "\(moment.rawValue)-\(momentKey)"
        guard !MascotMomentLedger.hasPlayed(key) else { return }
        if moment == .witness {
            let now = ProcessInfo.processInfo.systemUptime
            let since = MascotMomentLedger.lastWitnessUptime.map { now - $0 }
            guard MascotDirector.allowsWitness(secondsSinceLastWitness: since) else {
                MascotMomentLedger.record(key)
                return
            }
        }
        guard start(moment) else { return }
        MascotMomentLedger.record(key)
        if moment == .witness { MascotMomentLedger.lastWitnessUptime = ProcessInfo.processInfo.systemUptime }
        onMomentPlayed?(moment)
    }

    /// Starts the moment if the conditions allow it; `false` means it was declined (and may be offered again).
    private func start(_ moment: MascotMoment) -> Bool {
        let conditions = momentConditions
        switch moment {
        case .curl, .wake:
            let clip: MascotClip = moment == .curl ? .curl : .wake
            guard case .clip(let resolved, let nightFrames) = MascotTransition.resolve(clip, conditions: conditions),
                MascotClipPlayer.isAvailable(resolved, night: nightFrames)
            else { return true }
            activeClip = ActiveMascotClip(clip: resolved, night: nightFrames)
        case .witness:
            guard !conditions.isPaused else { return false }
            driver?.witness(conditions: conditions)
            startReaction(seconds: BedsideMoment.witnessDelaySeconds + MascotDirector.witnessSeconds)
        case .wave:
            guard !conditions.isNightCalm, !conditions.isPaused else { return false }
            isWaving = true
            waveTask?.cancel()
            waveTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(2.2))
                guard !Task.isCancelled else { return }
                isWaving = false
            }
        }
        return true
    }

    private func tap() {
        driver?.tap(conditions: conditions)
        if !conditions.isNightCalm { startReaction(seconds: 0.4) }
    }

    private func startReaction(seconds: Double) {
        guard !momentConditions.isPaused else { return }
        reactionTask?.cancel()
        isReacting = true
        reactionTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            isReacting = false
        }
    }
}

/// R6's SwiftUI stand-in for V1. Stop on the resting pose when the scene or accessibility settings pause it.
private struct MascotWavePoseModifier: ViewModifier {
    let canPlay: Bool
    @State private var wavePlayed = false
    @State private var trigger = 0

    func body(content: Content) -> some View {
        Group {
            if canPlay {
                content
                    .keyframeAnimator(initialValue: 0.0, trigger: trigger) { content, degrees in
                        content.rotationEffect(.degrees(degrees), anchor: UnitPoint(x: 0.6, y: MascotArt.floorY))
                    } keyframes: { _ in
                        CubicKeyframe(-3.0, duration: 0.24)
                        CubicKeyframe(3.0, duration: 0.28)
                        CubicKeyframe(-1.5, duration: 0.24)
                        CubicKeyframe(0.0, duration: 0.24)
                    }
            } else {
                content
            }
        }
        .onChange(of: canPlay, initial: true) { _, playable in
            guard playable, !wavePlayed else { return }
            wavePlayed = true
            trigger += 1
        }
    }
}

/// Three soft drift dots over the sleeping hedgehog at night (Spec §7: 22% opacity).
private struct SleepingDriftDots: View {
    let size: CGFloat
    let palette: NurseryPalette
    let isAnimated: Bool

    /// Diameter scale and unit offset (x, y) per dot.
    private static let specs: [[CGFloat]] = [[0.032, -0.07, 0.09], [0.044, -0.02, 0.03], [0.056, 0.03, -0.04]]

    var body: some View {
        let cluster = ZStack(alignment: .topTrailing) {
            Color.clear
            ZStack {
                ForEach(0..<Self.specs.count, id: \.self) { index in
                    let spec = Self.specs[index]
                    Circle().fill(palette.tintSleepInk)
                        .frame(width: max(3, size * spec[0]), height: max(3, size * spec[0]))
                        .offset(x: size * spec[1], y: size * spec[2])
                }
            }
            .padding([.top, .trailing], size * 0.08)
        }
        .opacity(0.22)
        if isAnimated {
            cluster.phaseAnimator([false, true]) { content, lifted in
                content.offset(x: lifted ? size * 0.02 : 0, y: lifted ? -size * 0.04 : 0)
            } animation: { _ in
                .easeInOut(duration: 3.0)
            }
        } else {
            cluster
        }
    }
}
