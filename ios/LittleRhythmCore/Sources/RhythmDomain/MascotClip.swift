import Foundation

/// Scale about `anchor`, then move by `offset`, all in unit canvas coordinates (`manifest.json` → `*_match_to_still`).
public struct MascotStillMatch: Equatable, Sendable {
    public let scale: Double
    public let anchorX, anchorY: Double
    public let offsetX, offsetY: Double

    public static let identity = MascotStillMatch(scale: 1, anchorX: 0.5, anchorY: 0.5, offsetX: 0, offsetY: 0)

    public func interpolated(toward progress: Double) -> MascotStillMatch {
        let amount = min(max(progress, 0), 1)
        return MascotStillMatch(
            scale: 1 + (scale - 1) * amount, anchorX: anchorX, anchorY: anchorY,
            offsetX: offsetX * amount, offsetY: offsetY * amount
        )
    }
}

/// The two Grok clips processed in R4b (`design/mascot/build1/README.md` → *Clip contract*).
public enum MascotClip: String, CaseIterable, Sendable {
    case curl, wake

    public static let framesPerSecond = 12.0

    public var frameCount: Int { self == .curl ? 37 : 30 }
    public var hasNightFrames: Bool { self == .curl }
    public var durationSeconds: Double { Double(frameCount) / Self.framesPerSecond }
    public var startStill: MascotMood { self == .curl ? .idle : .sleeping }
    public var endStill: MascotMood { self == .curl ? .sleeping : .idle }

    public var startMatch: MascotStillMatch {
        switch self {
        case .curl: return MascotStillMatch(scale: 0.9969, anchorX: 0.5056, anchorY: 0.9556, offsetX: 0, offsetY: 0)
        case .wake:
            return MascotStillMatch(scale: 1.195, anchorX: 0.5222, anchorY: 0.9361, offsetX: -0.0236, offsetY: 0.0306)
        }
    }

    public var endMatch: MascotStillMatch {
        switch self {
        case .curl:
            return MascotStillMatch(scale: 1.1993, anchorX: 0.5222, anchorY: 0.9333, offsetX: -0.0236, offsetY: 0.0333)
        case .wake: return MascotStillMatch(scale: 1.0031, anchorX: 0.5056, anchorY: 0.9556, offsetX: 0, offsetY: 0)
        }
    }

    /// `mascot_clip_<name>_<day|night>_<nn>`; `nil` when this clip has no frames for the theme.
    public func frameName(index: Int, night: Bool) -> String? {
        guard !night || hasNightFrames, (0..<frameCount).contains(index) else { return nil }
        let number = index < 10 ? "0\(index)" : "\(index)"
        return "mascot_clip_\(rawValue)_\(night ? "night" : "day")_\(number)"
    }
}

/// How a sleep start/stop hands over between stills (Spec §7 row "Sleep start / stop").
public enum MascotTransition: Equatable, Sendable {
    case clip(MascotClip, night: Bool)
    case crossfade(seconds: Double)

    public static func resolve(_ clip: MascotClip, conditions: MascotConditions) -> MascotTransition {
        if conditions.reduceMotion || conditions.isLowPower || !conditions.isVisible {
            return .crossfade(seconds: MascotDirector.crossfadeSeconds)
        }
        if conditions.isNightCalm && !clip.hasNightFrames {
            return .crossfade(seconds: MascotDirector.crossfadeSeconds)
        }
        return .clip(clip, night: conditions.isNightCalm)
    }
}

/// One instant of clip playback: which frame, how much of the matching still shows over it, and the frame's ease.
public struct MascotClipPlayhead: Equatable, Sendable {
    public let frameIndex: Int
    /// Opacity of the still drawn over the frame (start still during the first 160 ms, end still during the last).
    public let stillOpacity: Double
    public let stillIsEnd: Bool
    public let frameMatch: MascotStillMatch
    public let isFinished: Bool

    public static func at(_ clip: MascotClip, elapsed: Double) -> MascotClipPlayhead {
        let duration = clip.durationSeconds
        let fade = MascotDirector.crossfadeSeconds
        let time = max(0, elapsed)
        guard time < duration else {
            return MascotClipPlayhead(
                frameIndex: clip.frameCount - 1, stillOpacity: 1, stillIsEnd: true,
                frameMatch: clip.endMatch, isFinished: true
            )
        }
        let index = min(Int(time * MascotClip.framesPerSecond), clip.frameCount - 1)
        if time < fade {
            let remaining = 1 - smooth(time / fade)
            return MascotClipPlayhead(
                frameIndex: index, stillOpacity: remaining, stillIsEnd: false,
                frameMatch: clip.startMatch.interpolated(toward: remaining), isFinished: false
            )
        }
        let endProgress = smooth((time - (duration - fade)) / fade)
        return MascotClipPlayhead(
            frameIndex: index, stillOpacity: endProgress, stillIsEnd: true,
            frameMatch: clip.endMatch.interpolated(toward: endProgress), isFinished: false
        )
    }

    private static func smooth(_ value: Double) -> Double {
        let unit = min(max(value, 0), 1)
        return unit * unit * (3 - 2 * unit)
    }
}
