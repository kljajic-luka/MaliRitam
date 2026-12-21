import Foundation
import Testing

@testable import RhythmDomain

struct MascotLifeTests {
    private let day = MascotConditions(isNightCalm: false, reduceMotion: false)
    private let night = MascotConditions(isNightCalm: true, reduceMotion: false)

    @Test(arguments: [false, true])
    func breathShapeAndCadence(sleeping: Bool) {
        let settings = MascotLifeMode(sleeping: sleeping, night: false)
        let cadence = sleeping ? 5...8 : 6...9
        var track = MascotBreathTrack(seed: 19)
        var sinceSigh = 0
        for _ in 0..<80 {
            let end = track.cycle.end
            #expect(track.value(at: end - 0.000001, sleeping: sleeping) == 0)
            track.advance(to: end, settings: settings)
            let cycle = track.cycle
            let sigh = cycle.amplitude > 1.12
            sinceSigh += 1
            if sigh {
                #expect(cadence.contains(sinceSigh))
                sinceSigh = 0
            }
            #expect((0.88...1.12).contains(cycle.amplitude / (sigh ? 1.6 : 1)))
            #expect((0.92...1.08).contains(cycle.period / (settings.period * (sigh ? 1.3 : 1))))
            let peak = sleeping ? 0.45 : 0.38
            #expect(track.value(at: end, sleeping: sleeping) == 0)
            #expect(abs(track.value(at: end + cycle.period * peak, sleeping: sleeping) - cycle.amplitude) < 1e-9)
            #expect(track.value(at: end + cycle.period * 0.9, sleeping: sleeping) == 0)
        }
        #expect(sinceSigh < cadence.upperBound)
    }

    @Test func nightSettingsAndBagRefills() {
        let settings = MascotLifeMode(sleeping: false, night: true)
        #expect(settings.amplitude == 0.6 && settings.periodScale == 1.3 && settings.behaviourGap == 12.8...32)
        var bag = MascotBehaviourBag()
        var rng = SplitMix64(seed: 2)
        let draws = (0..<16).map { _ in bag.draw(night: false, using: &rng) }
        #expect(Set(draws.prefix(8)) == Set(MascotBehaviour.allCases))
        #expect(Set(draws.suffix(8)) == Set(MascotBehaviour.allCases) && draws[7] != draws[8])
        _ = bag.draw(night: false, using: &rng)
        let nightDraws = (0..<4).map { _ in bag.draw(night: true, using: &rng) }
        #expect(Set(nightDraws) == [.earFlick, .slowBlink, .headTilt, .sigh])
    }

    @Test func springOvershoot() {
        var spring = MascotTiltSpring()
        let peak =
            (1...240).map { tick in
                spring.advance(to: Double(tick) / 120) { _ in 1 }
                return spring.angle
            }.max() ?? 0
        #expect(peak > 1 && peak < 1.08)
    }

    @Test(arguments: [MascotReactions.Kind.logSaved, .hugReceived, .tap])
    func reactionWindows(_ kind: MascotReactions.Kind) {
        let lengths: [MascotReactions.Kind: Double] = [.logSaved: 1.5, .hugReceived: 2, .tap: 0.7]
        let length = lengths[kind] ?? 0
        var reactions = MascotReactions()
        #expect(reactions.start(kind, at: 0, conditions: day) == true)
        var frame = MascotRigFrame()
        reactions.apply(at: 0.58, to: &frame)
        #expect(frame.eyes == .happy && frame.isWarping)
        if kind == .hugReceived { #expect(frame.scaleX == 0.975 && frame.blushOpacity == 0.7) }
        #expect(reactions.start(.tap, at: length - 0.001, conditions: day) == false)
        #expect(reactions.start(.tap, at: length, conditions: day) == true)
    }

    @Test func nightTapAndSaveGate() {
        var reactions = MascotReactions()
        #expect(reactions.start(.tap, at: 0, conditions: night) == true)
        var frame = MascotRigFrame()
        reactions.apply(at: 0.17, to: &frame)
        #expect(frame.eyes == .closed && frame.spineSwell == 0)
        #expect(abs(reactions.breathElapsed(from: 0, to: 7) - (6 / 1.4 + 1)) < 1e-9)
        #expect(reactions.start(.logSaved, at: 5.99, conditions: night) == false)
        #expect(reactions.start(.logSaved, at: 6, conditions: night) == true)
        #expect(reactions.start(.logSaved, at: 65.99, conditions: night) == false)
        #expect(reactions.start(.logSaved, at: 66, conditions: night) == true)
    }

    @Test func seededFramesAndReducedMotion() {
        let clock = TestClock(now: Date(timeIntervalSince1970: 0), bootSessionId: "test", monotonicSeconds: 0)
        var life = MascotLife(seed: 42) { clock.monotonicSample()?.continuousSeconds ?? 0 }
        var replay = MascotLife(seed: 42) { clock.monotonicSample()?.continuousSeconds ?? 0 }
        for _ in 0..<600 {
            clock.advance(by: 0.1)
            #expect(life.sample(sleeping: false, conditions: day) == replay.sample(sleeping: false, conditions: day))
        }
        let reduced = MascotConditions(isNightCalm: false, reduceMotion: true)
        #expect(life.sample(sleeping: false, conditions: reduced) == MascotRigFrame())
    }

    @Test(arguments: [false, true])
    func dreamNoseAndCurl(nightCalm: Bool) {
        let conditions = nightCalm ? night : day
        let clock = TestClock(now: Date(timeIntervalSince1970: 0), bootSessionId: "test", monotonicSeconds: 0)
        var life = MascotLife(seed: 8) { clock.monotonicSample()?.continuousSeconds ?? 0 }
        let initial = life.sample(sleeping: true, conditions: conditions)
        #expect(initial.bellyRadius == SIMD2(0.40, 0.40) && !initial.isWarping)
        var peakNose = 0.0
        var peakScale = 1.0
        for index in 1...3700 {
            clock.advance(by: 1.0 / 30)
            let frame = life.sample(sleeping: true, conditions: conditions)
            if index < 540 { #expect(frame.noseTwitch == 0) }
            if index < 1800 { #expect(frame.scaleX == 1) }
            peakNose = max(peakNose, frame.noseTwitch)
            peakScale = max(peakScale, frame.scaleX)
        }
        #expect(peakNose > (nightCalm ? 0.55 : 0.95))
        #expect(abs(peakScale - (nightCalm ? 1.009 : 1.015)) < 0.001)
    }

    @Test func clampedUniformsAndNightIdleEars() {
        var frame = MascotRigFrame()
        frame.chestRise = 1
        frame.spineSwell = -1
        frame.headTiltDegrees = 20
        frame.bodyTiltDegrees = -20
        frame.scaleX = 0.5
        frame.scaleY = 2
        frame.clampUniforms()
        #expect(frame.chestRise == 0.040 && frame.spineSwell == -0.010)
        #expect(frame.headTiltDegrees == 3 && frame.bodyTiltDegrees == -1.6)
        #expect(frame.scaleX == 0.97 && frame.scaleY == 1.03)
        var idle = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: night), seed: 42)
        for tick in 0..<1200 {
            let sample = idle.sampleIdle(at: Double(tick) / 30)
            #expect(sample.earLeftDegrees == 0 && sample.earRightDegrees == 0)
        }
    }
}
// Scratch line for the Fast lane 02 proof.
