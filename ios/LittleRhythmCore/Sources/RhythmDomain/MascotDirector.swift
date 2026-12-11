import Foundation

/// Build #1 hedgehog moods (`ADR-034`, Spec §7). `tap` is a short reaction layered on top of `idle`.
public enum MascotMood: String, CaseIterable, Hashable, Sendable {
    case idle, sleeping, witness, wave, reader, shelter, tap
}

/// What the screen and system allow right now. Any pause condition freezes the rig on its still.
public struct MascotConditions: Equatable, Sendable {
    public var isNightCalm: Bool
    public var reduceMotion: Bool
    public var isVisible: Bool
    public var isLowPower: Bool
    /// Another continuous animation already runs on this screen (`ADR-024`: one per screen).
    public var suppressContinuous: Bool

    public init(
        isNightCalm: Bool, reduceMotion: Bool, isVisible: Bool = true, isLowPower: Bool = false,
        suppressContinuous: Bool = false
    ) {
        self.isNightCalm = isNightCalm
        self.reduceMotion = reduceMotion
        self.isVisible = isVisible
        self.isLowPower = isLowPower
        self.suppressContinuous = suppressContinuous
    }

    /// Spec §7: pause offscreen, backgrounded, in Low Power Mode or under Reduce Motion.
    public var isPaused: Bool { !isVisible || isLowPower || reduceMotion }
    public var allowsContinuous: Bool { !isPaused && !suppressContinuous }
}

/// Spec §7 always-on rig parameters for one mood under the current conditions.
public struct MascotRigPolicy: Equatable, Sendable {
    public let isAnimated: Bool
    public let breathPeriodSeconds: Double
    public let bellySwell: Double
    public let blinks: Bool
    public let blinkStepSeconds: Double
    /// The common gap between blinks; a rarer long pause (`longBlinkPauseSeconds`) skews the spread to the right.
    public let blinkIntervalSeconds: ClosedRange<Double>
    public let longBlinkPauseChance: Double
    public let longBlinkPauseSeconds: ClosedRange<Double>
    public let doubleBlinkChance: Double
    public let earsTwitch: Bool
    public let showsDriftDots: Bool
    public let driftDotOpacity: Double
    /// `TimelineView` ceiling for the idle rig (Spec §7: ≤ 30 Hz).
    public let maxFrameRate: Double
}

/// Eye layer drawn over the rig base (open = no patch).
public enum MascotEyes: String, Sendable { case open, half, closed, happy }

/// Pure mood state machine and timing tables for the hedgehog engine (Spec §7).
public enum MascotDirector {
    public static let blinkFrames: [MascotEyes] = [.half, .closed, .half]
    public static let dayBlinkSeconds = 0.18
    public static let nightBlinkSeconds = 0.24
    public static let doubleBlinkGapSeconds = 0.12
    public static let earTwitchDegrees = 4.0
    public static let earTwitchSeconds = 0.28
    public static let earLagSeconds = 0.08
    public static let earStillnessSeconds: ClosedRange<Double> = 6.0...14.0
    public static let tapHappyEyesSeconds = 0.28
    public static let tapNightBreathSlowdown = 1.4
    public static let tapNightSlowSeconds = 6.0
    public static let witnessSeconds = 1.6
    /// Night polish (`FD #25`): one witness per burst of logs, so three quick logs read as one calm nod.
    public static let witnessBurstSeconds = 60.0
    /// Right-skewed human-like blink spread: mostly 4–9 s by day, about 1 in 8 a 12–16 s pause (mean ≈ 7.4 s,
    /// close to the measured adult interblink mean), fewer blinks in Night Calm, double blink about 1 in 8.
    public static let dayBlinkIntervalSeconds: ClosedRange<Double> = 4.0...9.0
    public static let nightBlinkIntervalSeconds: ClosedRange<Double> = 6.0...11.0
    public static let longBlinkPauseChance = 0.125
    public static let longBlinkPauseSeconds: ClosedRange<Double> = 12.0...16.0
    public static let doubleBlinkChance = 0.125
    public static let crossfadeSeconds = 0.16
    public static let recentCommitSeconds = 4.0
    public static let morningWaveHours = 7..<10

    public static func policy(for mood: MascotMood, conditions: MascotConditions) -> MascotRigPolicy {
        let night = conditions.isNightCalm
        let sleeping = mood == .sleeping
        let pose = mood == .reader || mood == .shelter || mood == .wave
        let animated = conditions.allowsContinuous && !(pose && night)
        let period: Double = sleeping ? (night ? 6.0 : 5.5) : (night ? 5.9 : 4.5)
        let step = (night ? nightBlinkSeconds : dayBlinkSeconds) / Double(blinkFrames.count)
        return MascotRigPolicy(
            isAnimated: animated,
            breathPeriodSeconds: period,
            bellySwell: animated ? (night ? 0.009 : 0.018) : 0,
            blinks: animated && !sleeping && !pose,
            blinkStepSeconds: step,
            blinkIntervalSeconds: night ? nightBlinkIntervalSeconds : dayBlinkIntervalSeconds,
            longBlinkPauseChance: longBlinkPauseChance,
            longBlinkPauseSeconds: longBlinkPauseSeconds,
            doubleBlinkChance: doubleBlinkChance,
            earsTwitch: animated && !night && !sleeping && !pose,
            showsDriftDots: sleeping && night && !conditions.reduceMotion,
            driftDotOpacity: 0.22,
            maxFrameRate: 30
        )
    }

    /// Spec §7 Witness: day 2.5° tilt + slow blink + blush; night 1.2° nod, no blush; none under Reduce Motion.
    public static func witness(conditions: MascotConditions) -> (tiltDegrees: Double, blush: Bool)? {
        guard !conditions.reduceMotion else { return nil }
        return conditions.isNightCalm ? (1.2, false) : (2.5, true)
    }

    /// A witness plays only if none played in the last `witnessBurstSeconds` (`nil` = none yet this run).
    public static func allowsWitness(secondsSinceLastWitness: Double?) -> Bool {
        guard let secondsSinceLastWitness else { return true }
        return secondsSinceLastWitness < 0 || secondsSinceLastWitness >= witnessBurstSeconds
    }

    /// The one-shot moment Home plays for a freshly committed log, if any.
    public static func reaction(toCommitted kind: EventKind, createdAt: Date, now: Date) -> MascotMood? {
        guard now.timeIntervalSince(createdAt) < recentCommitSeconds, now >= createdAt.addingTimeInterval(-1) else {
            return nil
        }
        switch kind {
        case .feed, .diaper: return .witness
        case .sleep, .tummyTime: return nil
        }
    }

    /// The wake clip plays only when a running sleep was just stopped (end ≈ save time), never for a backfilled sleep.
    public static func isLiveSleepStop(endedAt: Date, createdAt: Date) -> Bool {
        abs(createdAt.timeIntervalSince(endedAt)) <= 5
    }

    /// The sleep curl plays only when the sleep has just started (not when Home reopens mid-sleep).
    public static func shouldCurl(sleepStartedAt: Date, now: Date) -> Bool {
        let age = now.timeIntervalSince(sleepStartedAt)
        return age >= -1 && age < recentCommitSeconds
    }

    /// Spec §7 Wave: once per morning, 07–10 local, never in Night Calm or under Reduce Motion.
    public static func shouldWaveThisMorning(
        now: Date, timeZone: TimeZone, lastWaveDayKey: String?, conditions: MascotConditions
    ) -> Bool {
        guard !conditions.isNightCalm, !conditions.reduceMotion else { return false }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        guard morningWaveHours.contains(calendar.component(.hour, from: now)) else { return false }
        return dayKey(now, timeZone: timeZone) != lastWaveDayKey
    }

    public static func dayKey(_ date: Date, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return "\(parts.year ?? 0)-\(parts.month ?? 0)-\(parts.day ?? 0)"
    }
}

/// Deterministic generator so blink and ear schedules are testable (`@Test` injects a fixed seed).
public struct SplitMix64: RandomNumberGenerator, Sendable {
    private var state: UInt64
    public init(seed: UInt64) { state = seed }
    public mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var mixed = state
        mixed = (mixed ^ (mixed >> 30)) &* 0xBF58_476D_1CE4_E5B9
        mixed = (mixed ^ (mixed >> 27)) &* 0x94D0_49BB_1331_11EB
        return mixed ^ (mixed >> 31)
    }
}

/// Lazily advancing blink / ear / breath schedule. Call `sample(at:)` with a monotonic time in seconds.
public struct MascotRigSchedule: Sendable {
    public private(set) var policy: MascotRigPolicy
    private var rng: SplitMix64
    private var lastTime: Double?
    private var breathPhase = 0.0
    private var nextBlinkAt: Double
    private var blinkStart = -1.0
    private var blinkRepeats = 1
    private var blinkStepScale = 1.0
    private var nextTwitchAt: Double
    private var twitchStart = -1.0
    private var twitchBoth = false
    private var twitchLeft = true
    private var happyUntil = -1.0
    private var slowUntil = -1.0
    private var witnessStart = -1.0
    private var witnessPose: (tiltDegrees: Double, blush: Bool)?

    public init(policy: MascotRigPolicy, seed: UInt64, startTime: Double = 0) {
        self.policy = policy
        rng = SplitMix64(seed: seed)
        nextBlinkAt = startTime + Self.blinkGap(policy: policy, using: &rng)
        nextTwitchAt = startTime + Double.random(in: MascotDirector.earStillnessSeconds, using: &rng)
    }

    public mutating func update(policy: MascotRigPolicy) { self.policy = policy }

    /// Spec §7 Tap: day = happy eyes + ear wiggle (≈ 280 ms); night = breath slows only.
    public mutating func tap(at time: Double, conditions: MascotConditions) {
        guard !conditions.reduceMotion else { return }
        if conditions.isNightCalm {
            slowUntil = time + MascotDirector.tapNightSlowSeconds
        } else {
            happyUntil = time + MascotDirector.tapHappyEyesSeconds
            startTwitch(at: time + MascotDirector.earLagSeconds, both: true)
        }
    }

    public mutating func witness(at time: Double, conditions: MascotConditions) {
        guard let pose = MascotDirector.witness(conditions: conditions) else { return }
        witnessPose = pose
        witnessStart = time
        blinkStart = time + 0.4
        blinkRepeats = 1
        blinkStepScale = 2.0
        if !conditions.isNightCalm { startTwitch(at: time + MascotDirector.earLagSeconds, both: true) }
    }

    public mutating func sample(at time: Double) -> MascotRigFrame {
        let delta = max(0, time - (lastTime ?? time))
        lastTime = time
        skipBacklog(at: time)
        var frame = MascotRigFrame()
        let period = policy.breathPeriodSeconds * (time < slowUntil ? MascotDirector.tapNightBreathSlowdown : 1)
        breathPhase = (breathPhase + delta / period).truncatingRemainder(dividingBy: 1)
        frame.bellySwell = policy.bellySwell * (0.5 - 0.5 * cos(2 * .pi * breathPhase))
        frame.eyes = time < happyUntil ? .happy : eyes(at: time)
        applyEars(at: time, to: &frame)
        applyWitness(at: time, to: &frame)
        return frame
    }

    mutating func sampleIdle(at time: Double) -> MascotRigFrame {
        skipBacklog(at: time)
        var frame = MascotRigFrame()
        frame.eyes = eyes(at: time)
        if policy.earsTwitch { applyEars(at: time, to: &frame, paired: true) }
        return frame
    }

    /// After a long pause (background, offscreen, Low Power) start fresh instead of draining one blink per frame.
    private mutating func skipBacklog(at time: Double) {
        if time - nextBlinkAt > max(policy.blinkIntervalSeconds.upperBound, policy.longBlinkPauseSeconds.upperBound) {
            nextBlinkAt = time + Self.blinkGap(policy: policy, using: &rng)
        }
        if time - nextTwitchAt > MascotDirector.earStillnessSeconds.upperBound {
            nextTwitchAt = time + Double.random(in: MascotDirector.earStillnessSeconds, using: &rng)
        }
    }

    private mutating func eyes(at time: Double) -> MascotEyes {
        if policy.blinks, blinkStart < 0 || time > blinkEnd, time >= nextBlinkAt {
            blinkStart = nextBlinkAt
            blinkRepeats = Double.random(in: 0..<1, using: &rng) < policy.doubleBlinkChance ? 2 : 1
            blinkStepScale = 1
            nextBlinkAt = blinkEnd + Self.blinkGap(policy: policy, using: &rng)
        }
        guard blinkStart >= 0, time >= blinkStart, time < blinkEnd else { return .open }
        let single = blinkSingleSeconds
        let local = (time - blinkStart).truncatingRemainder(dividingBy: single + MascotDirector.doubleBlinkGapSeconds)
        guard local < single else { return .open }
        let index = min(Int(local / (policy.blinkStepSeconds * blinkStepScale)), MascotDirector.blinkFrames.count - 1)
        return MascotDirector.blinkFrames[index]
    }

    /// Draws one right-skewed blink gap: usually the common range, occasionally a long still pause.
    private static func blinkGap(policy: MascotRigPolicy, using rng: inout SplitMix64) -> Double {
        let isLongPause = Double.random(in: 0..<1, using: &rng) < policy.longBlinkPauseChance
        return Double.random(in: isLongPause ? policy.longBlinkPauseSeconds : policy.blinkIntervalSeconds, using: &rng)
    }

    private var blinkSingleSeconds: Double {
        policy.blinkStepSeconds * blinkStepScale * Double(MascotDirector.blinkFrames.count)
    }

    private var blinkEnd: Double {
        blinkStart + Double(blinkRepeats) * blinkSingleSeconds
            + Double(blinkRepeats - 1) * MascotDirector.doubleBlinkGapSeconds
    }

    private mutating func startTwitch(at time: Double, both: Bool) {
        twitchStart = time
        twitchBoth = both
        nextTwitchAt =
            time + MascotDirector.earTwitchSeconds
            + Double.random(in: MascotDirector.earStillnessSeconds, using: &rng)
    }

    private mutating func applyEars(at time: Double, to frame: inout MascotRigFrame, paired: Bool = false) {
        if policy.earsTwitch, time >= nextTwitchAt {
            twitchLeft = Bool.random(using: &rng)
            startTwitch(at: nextTwitchAt, both: paired && Bool.random(using: &rng))
            if paired, twitchBoth { nextTwitchAt += MascotDirector.earLagSeconds }
        }
        let elapsed = time - twitchStart
        guard twitchStart >= 0 else { return }
        let lag = paired ? MascotDirector.earLagSeconds : 0
        if twitchBoth || twitchLeft { frame.earLeftDegrees = -twitchAngle(at: elapsed - (twitchLeft ? 0 : lag)) }
        if twitchBoth || !twitchLeft { frame.earRightDegrees = twitchAngle(at: elapsed - (twitchLeft ? lag : 0)) }
    }

    private func twitchAngle(at elapsed: Double) -> Double {
        let unit = elapsed / MascotDirector.earTwitchSeconds
        guard (0..<1).contains(unit) else { return 0 }
        return MascotDirector.earTwitchDegrees * sin(2 * .pi * unit) * (1 - unit)
    }

    private func applyWitness(at time: Double, to frame: inout MascotRigFrame) {
        guard let witnessPose, witnessStart >= 0 else { return }
        let unit = (time - witnessStart) / MascotDirector.witnessSeconds
        guard unit >= 0, unit < 1 else { return }
        let envelope = sin(.pi * unit)
        frame.headTiltDegrees = witnessPose.tiltDegrees * envelope
        frame.blushOpacity = witnessPose.blush ? 0.5 * envelope : 0
    }
}
