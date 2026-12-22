import Foundation

/// What the daytime Home plays, each once and never in a loop (`FD #32` Q9, `ADR-043`): a stretch under a falling petal
/// on the first open of a day, a blink when the app opens again, one ripple on the water after a save. The times are
/// those of the chosen study, in seconds.
public enum MascotGreeting: Equatable, Sendable {
    case stretch, blink, ripple

    /// Nothing is left to draw after this.
    public var durationSeconds: Double {
        switch self {
        case .stretch: 3.32
        case .blink: 0.68
        case .ripple: 0.95
        }
    }

    public var movesHedgehog: Bool { self != .ripple }

    public static func onOpen(dayKey: String, lastGreetingDayKey: String) -> MascotGreeting {
        dayKey == lastGreetingDayKey ? .blink : .stretch
    }

    /// Never at night, under Reduce Motion, in Low Power Mode, out of sight or while something else has priority.
    public static func isAllowed(_ conditions: MascotConditions) -> Bool {
        conditions.allowsContinuous && !conditions.isNightCalm
    }

    /// The picture of the 37-frame `wakestretch` clip that shows at this moment. The last one is the seated pose. The
    /// one before it, with closed eyes, is the return blink; the stretch leaves it out, or the waking eyes would flicker.
    public func hedgehogFrame(at seconds: Double) -> Int {
        guard self == .stretch else { return seconds >= 0.42 && seconds < 0.58 ? Self.lastFrame - 1 : Self.lastFrame }
        let beats = Self.stretchBeats
        for (last, next) in zip(beats, beats.dropFirst()) where seconds <= next.at {
            let progress = max(0, (seconds - last.at) / (next.at - last.at))
            return Int((last.frame + (next.frame - last.frame) * progress).rounded())
        }
        return Self.lastFrame
    }

    /// How far the petal of the stretch has fallen, 0 to 1. It lands on the water just as the rings start.
    public func petalFall(at seconds: Double) -> Double? {
        self == .stretch ? Self.progress(seconds - 0.41, of: 2.01) : nil
    }

    /// How far each ring of the one ripple has spread, 0 to 1.
    public func rings(at seconds: Double) -> [Double] {
        guard self != .blink else { return [] }
        let landing = self == .stretch ? 2.36 : 0
        return [0, 0.17].compactMap { Self.progress(seconds - landing - $0, of: 0.76) }
    }

    public static let lastFrame = 36
    private static let stretchBeats: [(at: Double, frame: Double)] = [
        (0, 0), (0.21, 3), (0.64, 11), (0.94, 16), (1.32, 21), (1.57, 22), (1.92, 27), (2.2, 31), (2.34, 32),
        (2.52, 34),
    ]

    private static func progress(_ seconds: Double, of duration: Double) -> Double? {
        seconds > 0 && seconds < duration ? seconds / duration : nil
    }
}
