import Foundation

public struct MascotReactions: Sendable {
    public enum Kind: Sendable { case logSaved, hugReceived, tap }

    private struct Playing {
        let kind: Kind
        let start: Double
        let night: Bool
        let reduced: Bool
        var duration: Double {
            switch kind {
            case .logSaved: 1.5
            case .hugReceived: reduced ? 2.02 : 2
            case .tap: night ? MascotDirector.tapNightSlowSeconds : 0.7
            }
        }
    }

    private var active: Playing?
    private var lastSave: Double?

    mutating func start(_ kind: Kind, at time: Double, conditions: MascotConditions) -> Bool {
        guard conditions.isVisible, !conditions.isLowPower, !conditions.reduceMotion || kind == .hugReceived,
            active.map({ time >= $0.start + $0.duration }) ?? true
        else { return false }
        if kind == .logSaved {
            guard MascotDirector.allowsWitness(secondsSinceLastWitness: lastSave.map({ time - $0 })) else {
                return false
            }
            lastSave = time
        }
        active = Playing(kind: kind, start: time, night: conditions.isNightCalm, reduced: conditions.reduceMotion)
        return true
    }

    mutating func cancelIfInterrupted(_ conditions: MascotConditions) {
        if let active,
            !conditions.isVisible || conditions.isLowPower
                || conditions.reduceMotion != active.reduced || conditions.isNightCalm != active.night
        {
            self.active = nil
        }
    }

    func breathElapsed(from start: Double, to end: Double) -> Double {
        guard let active, active.kind == .tap, active.night else { return end - start }
        let overlap = max(0, min(end, active.start + active.duration) - max(start, active.start))
        return end - start - overlap * (1 - 1 / MascotDirector.tapNightBreathSlowdown)
    }

    func apply(at now: Double, to frame: inout MascotRigFrame) {
        guard let active, now < active.start + active.duration else { return }
        let time = now - active.start
        let night = active.night
        switch active.kind {
        case .logSaved:
            frame.chestRise += (night ? 0.012 : 0.022) * mascotEnvelope(time, rise: 0.6, hold: 1.1, end: 1.5)
            if (0.55..<1.1).contains(time) { frame.eyes = night ? .half : .happy }
            if time >= 1.1 { frame.spineSwell = (night ? 0.6 : 1) * ripple(time - 1.1, frequency: 3, decay: 4) }
        case .hugReceived:
            if active.reduced {
                frame.heartPoseOpacity = mascotEnvelope(time, rise: 0.16, hold: 1.86, end: 2.02)
            } else {
                applyHug(at: time, night: night, to: &frame)
            }
        case .tap:
            if night {
                frame.eyes = Self.slowBlink(at: time, night: true) ?? frame.eyes
            } else if time < 0.6 {
                frame.eyes = .happy
                frame.spineSwell = ripple(time, frequency: 6, decay: 6)
            }
        }
    }

    private func applyHug(at time: Double, night: Bool, to frame: inout MascotRigFrame) {
        let squeeze = mascotEnvelope(time, rise: 0.4, hold: 1.5, end: 2)
        frame.scaleX *= 1 - 0.025 * squeeze
        frame.scaleY *= 1 + 0.015 * squeeze
        if (0.1..<1.6).contains(time) { frame.eyes = night ? .half : .happy }
        frame.blushOpacity = (night ? 0.35 : 0.7) * squeeze
        if (0.3..<1.5).contains(time) { frame.heartProgress = (time - 0.3) / 1.2 }
    }

    static func slowBlink(at time: Double, night: Bool) -> MascotEyes? {
        let step = night ? 0.16 : 0.12
        guard (0..<(step * 3)).contains(time) else { return nil }
        return MascotDirector.blinkFrames[min(2, Int(time / step))]
    }

    private func ripple(_ time: Double, frequency: Double, decay: Double) -> Double {
        0.004 * sin(2 * .pi * frequency * time) * exp(-decay * time)
    }
}

func mascotEnvelope(_ time: Double, rise: Double, hold: Double, end: Double, easeOut: Bool = false) -> Double {
    guard (0..<end).contains(time) else { return 0 }
    if time < rise {
        let unit = time / rise
        return easeOut ? 1 - pow(1 - unit, 3) : unit * unit * (3 - 2 * unit)
    }
    if time <= hold { return 1 }
    let unit = (end - time) / (end - hold)
    return unit * unit * (3 - 2 * unit)
}
