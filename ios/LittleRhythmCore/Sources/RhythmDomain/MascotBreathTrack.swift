import Foundation

struct MascotBreathTrack {
    struct Cycle {
        var start = 0.0
        var period = 0.0
        var amplitude = 0.0
        var end: Double { start + period }
    }

    private(set) var cycle = Cycle()
    private var rng: SplitMix64
    private var untilSigh = 0
    var forceSigh = false

    init(seed: UInt64) { rng = SplitMix64(seed: seed) }

    mutating func advance(to time: Double, settings: MascotLifeMode) {
        let cadence = settings.sleeping ? 5...8 : 6...9
        if untilSigh == 0 { untilSigh = Int.random(in: cadence, using: &rng) }
        while time >= cycle.end {
            untilSigh -= 1
            let sigh = forceSigh || untilSigh == 0
            cycle = Cycle(
                start: cycle.end,
                period: settings.period * Double.random(in: 0.92...1.08, using: &rng) * (sigh ? 1.3 : 1),
                amplitude: Double.random(in: 0.88...1.12, using: &rng) * (sigh ? 1.6 : 1))
            if sigh {
                untilSigh = Int.random(in: cadence, using: &rng)
                forceSigh = false
            }
        }
    }

    func value(at time: Double, sleeping: Bool) -> Double {
        // The ear lag is shorter than the rest at the end of even the shortest breath.
        guard cycle.period > 0, time >= cycle.start else { return 0 }
        let phase = (time - cycle.start) / cycle.period
        let inhale = sleeping ? 0.45 : 0.38
        if phase < inhale { return cycle.amplitude * (0.5 - 0.5 * cos(.pi * phase / inhale)) }
        if phase < 0.85 {
            return cycle.amplitude * (0.5 + 0.5 * cos(.pi * (phase - inhale) / (0.85 - inhale)))
        }
        return 0
    }
}
