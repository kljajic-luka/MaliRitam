import Foundation

/// The living rig runs on caller-supplied monotonic seconds. Sample on condition changes as well as frame ticks.
public struct MascotLife: Sendable {
    private let clock: @Sendable () -> Double
    private var rng: SplitMix64
    private var idle: MascotRigSchedule?
    private var mode: MascotLifeMode?
    private var start = 0.0
    private var lastTime = 0.0
    private var breathTime = 0.0
    private var breath = MascotBreathTrack(seed: 0)
    private var swayPhase = SIMD2<Double>.zero
    private var bag = MascotBehaviourBag()
    private var nextBehaviour = 0.0
    private var behaviour: MascotGesture?
    private var nose = MascotInterval(gap: 18...35)
    private var curl = MascotInterval(gap: 60...120)
    private var spring = MascotTiltSpring()
    private var reactions = MascotReactions()

    public init(seed: UInt64, clock: @escaping @Sendable () -> Double) {
        self.clock = clock
        rng = SplitMix64(seed: seed)
    }

    /// The caller supplies committed-log eligibility and handles touch-down haptics.
    @discardableResult
    public mutating func react(to kind: MascotReactions.Kind, sleeping: Bool, conditions: MascotConditions) -> Bool {
        let now = clock()
        _ = frame(at: now, sleeping: sleeping, conditions: conditions)
        return reactions.start(kind, at: lastTime, conditions: conditions)
    }

    public mutating func sample(sleeping: Bool, conditions: MascotConditions) -> MascotRigFrame {
        frame(at: clock(), sleeping: sleeping, conditions: conditions)
    }

    private mutating func frame(at time: Double, sleeping: Bool, conditions: MascotConditions) -> MascotRigFrame {
        let settings = MascotLifeMode(sleeping: sleeping, night: conditions.isNightCalm)
        let now = max(lastTime, time.isFinite ? time : lastTime)
        var frame = MascotRigFrame()
        frame.sleeping = sleeping
        frame.night = settings.night
        reactions.cancelIfInterrupted(conditions)
        if conditions.allowsContinuous {
            if mode != settings || now - lastTime > 180 {
                resetLife(at: now, settings: settings, conditions: conditions)
            }
            applyLife(at: now, settings: settings, to: &frame)
        } else {
            mode = nil
        }
        lastTime = now
        reactions.apply(at: now, to: &frame)
        frame.clampUniforms()
        return frame
    }

    private mutating func resetLife(at now: Double, settings: MascotLifeMode, conditions: MascotConditions) {
        mode = settings
        start = now
        lastTime = now
        breathTime = 0
        breath = MascotBreathTrack(seed: rng.next())
        bag = MascotBehaviourBag()
        swayPhase = SIMD2(Double.random(in: 0...(2 * .pi), using: &rng), Double.random(in: 0...(2 * .pi), using: &rng))
        behaviour = nil
        nextBehaviour = Double.random(in: settings.behaviourGap, using: &rng)
        nose.reset(seed: rng.next())
        curl.reset(seed: rng.next())
        spring = MascotTiltSpring()
        let policy = MascotDirector.policy(for: settings.sleeping ? .sleeping : .idle, conditions: conditions)
        idle = MascotRigSchedule(policy: policy, seed: rng.next())
    }

    private mutating func applyLife(at now: Double, settings: MascotLifeMode, to frame: inout MascotRigFrame) {
        let age = now - start
        breathTime += reactions.breathElapsed(from: lastTime, to: now)
        if settings.sleeping {
            let noseTime = nose.elapsed(at: age)
            frame.noseTwitch = settings.amplitude * (nosePulse(noseTime) + nosePulse(noseTime - 0.25))
            let curlStart = age - curl.elapsed(at: age)
            let curlAmount = reCurl(at: age - curlStart)
            let squash = 0.015 * settings.amplitude * curlAmount
            frame.scaleX += squash
            frame.scaleY -= squash
            frame.bodyTiltDegrees = 0.8 * settings.amplitude * curlAmount
            spring.advance(to: age) { 0.8 * settings.amplitude * reCurl(at: $0 - curlStart) }
            frame.bodyTiltDegrees += 0.15 * (1 - curlAmount) * (spring.angle - frame.bodyTiltDegrees)
        } else {
            let idleFrame = idle?.sampleIdle(at: age) ?? MascotRigFrame()
            frame.eyes = idleFrame.eyes
            frame.earLeftDegrees = idleFrame.earLeftDegrees
            frame.earRightDegrees = idleFrame.earRightDegrees
            let swayTime = age / settings.periodScale
            frame.bodyTiltDegrees =
                0.9 * settings.amplitude
                * (0.6 * sin(2 * .pi * swayTime / 11 + swayPhase.x)
                    + 0.4 * sin(2 * .pi * swayTime / 17 + swayPhase.y))
            advanceBehaviour(at: age, now: now, settings: settings)
            behaviour?.apply(at: age, settings: settings, to: &frame)
            let gesture = behaviour
            spring.advance(to: age) { gesture?.tilt(at: $0, amplitude: settings.amplitude) ?? 0 }
            frame.tiltTrail = spring.angle - frame.headTiltDegrees
            frame.earLeftDegrees -= 1.4 * frame.tiltTrail
            frame.earRightDegrees -= 1.4 * frame.tiltTrail
        }

        breath.advance(to: breathTime, settings: settings)
        frame.breath = breath.value(at: breathTime, sleeping: settings.sleeping)
        frame.chestRise += (settings.sleeping ? 0.016 : 0.010) * settings.amplitude * frame.breath
        frame.bellySwell = (settings.sleeping ? 0.022 : 0.014) * settings.amplitude * frame.breath
        let laggedTime = breathTime - reactions.breathElapsed(from: now - 0.08, to: now)
        frame.earLift = -0.006 * settings.amplitude * breath.value(at: laggedTime, sleeping: settings.sleeping)
    }

    private mutating func advanceBehaviour(at age: Double, now: Double, settings: MascotLifeMode) {
        while age >= nextBehaviour {
            let kind = bag.draw(night: settings.night, using: &rng)
            behaviour = MascotGesture(kind: kind, start: nextBehaviour, left: Bool.random(using: &rng))
            if kind == .sigh {
                let elapsed = reactions.breathElapsed(from: start + nextBehaviour, to: now)
                breath.advance(to: breathTime - elapsed, settings: settings)
                breath.forceSigh = true
            }
            nextBehaviour +=
                kind.duration(night: settings.night) + Double.random(in: settings.behaviourGap, using: &rng)
        }
    }
}

private struct MascotGesture {
    let kind: MascotBehaviour
    let start: Double
    let left: Bool

    func apply(at age: Double, settings: MascotLifeMode, to frame: inout MascotRigFrame) {
        let time = age - start
        guard time < kind.duration(night: settings.night) else { return }
        frame.headTiltDegrees = tilt(at: age, amplitude: settings.amplitude)
        switch kind {
        case .earFlick:
            let unit = time / 0.32
            let angle = 5 * sin(2 * .pi * unit) * (1 - unit) * settings.amplitude
            frame.earLeftDegrees -= left ? angle : 0
            frame.earRightDegrees += left ? 0 : angle
        case .slowBlink: frame.eyes = MascotReactions.slowBlink(at: time, night: settings.night) ?? frame.eyes
        case .headTilt:
            frame.headTiltDegrees =
                2.5 * settings.amplitude
                * mascotEnvelope(time, rise: 0.6, hold: 1.8, end: 2.6, easeOut: true)
        case .sigh: break
        case .sniff: frame.noseTwitch = nosePulse(time) + nosePulse(time - 0.27) + nosePulse(time - 0.54)
        case .lookUp:
            if time < 0.15 || time >= 1.25 { frame.eyes = .half }
        case .earPerk:
            let angle = 5 * mascotEnvelope(time, rise: 0.15, hold: 0.30, end: 0.50)
            frame.earLeftDegrees -= angle
            frame.earRightDegrees += angle
        case .shoulderLift: frame.chestRise += 0.012 * sin(.pi * time / 0.9)
        }
    }

    func tilt(at age: Double, amplitude: Double) -> Double {
        let time = age - start
        switch kind {
        case .headTilt: return 2.5 * amplitude * mascotEnvelope(time, rise: 0.6, hold: 1.8, end: 2.6, easeOut: true)
        case .lookUp: return -2 * mascotEnvelope(time, rise: 0.4, hold: 1, end: 1.4, easeOut: true)
        default: return 0
        }
    }
}

private struct MascotInterval {
    let gap: ClosedRange<Double>
    private var rng = SplitMix64(seed: 0)
    private var next = 0.0
    private var start = -Double.infinity

    init(gap: ClosedRange<Double>) { self.gap = gap }

    mutating func reset(seed: UInt64) {
        rng = SplitMix64(seed: seed)
        start = -.infinity
        next = Double.random(in: gap, using: &rng)
    }

    mutating func elapsed(at time: Double) -> Double {
        while time >= next {
            start = next
            next += Double.random(in: gap, using: &rng)
        }
        return time - start
    }
}

struct MascotTiltSpring {
    private static let step = 1.0 / 120
    private(set) var angle = 0.0
    private var velocity = 0.0
    private var time = 0.0

    mutating func advance(to age: Double, target: (Double) -> Double) {
        time = max(time, age - 2)
        while time + Self.step <= age {
            time += Self.step
            let omega = 9.0
            velocity += (omega * omega * (target(time) - angle) - 2 * 0.75 * omega * velocity) * Self.step
            angle += velocity * Self.step
        }
    }
}

struct MascotLifeMode: Equatable {
    let sleeping: Bool
    let night: Bool
    var amplitude: Double { night ? 0.6 : 1 }
    var periodScale: Double { night ? 1.3 : 1 }
    var period: Double { sleeping ? (night ? 7.3 : 5.6) : (night ? 4.7 : 3.6) }
    var behaviourGap: ClosedRange<Double> { night ? (8 * 1.6)...(20 * 1.6) : 6...14 }
}

enum MascotBehaviour: Double, CaseIterable {
    case earFlick = 0.32
    case slowBlink = 0.36
    case headTilt = 2.6
    case sigh = 0
    case sniff = 0.66
    case lookUp = 1.4
    case earPerk = 0.5
    case shoulderLift = 0.9

    func duration(night: Bool) -> Double { self == .slowBlink && night ? 0.48 : rawValue }
}

struct MascotBehaviourBag {
    private static let nightBag: [MascotBehaviour] = [.earFlick, .slowBlink, .headTilt, .sigh]
    private var cards: [MascotBehaviour] = []
    private var last: MascotBehaviour?
    private var night: Bool?

    mutating func draw(night: Bool, using rng: inout SplitMix64) -> MascotBehaviour {
        if self.night != night || cards.isEmpty {
            self.night = night
            cards = night ? Self.nightBag : MascotBehaviour.allCases
            cards.shuffle(using: &rng)
            if cards.last == last { cards.swapAt(cards.count - 1, 0) }
        }
        let kind = cards.removeLast()
        last = kind
        return kind
    }
}

private func nosePulse(_ time: Double) -> Double {
    (0..<0.12).contains(time) ? sin(.pi * time / 0.12) : 0
}

private func reCurl(at time: Double) -> Double {
    mascotEnvelope(time, rise: 1, hold: 1, end: 1.8)
}
