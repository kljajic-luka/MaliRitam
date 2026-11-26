import Foundation

/// Named Calm Premium (ADR-024) motion tokens.
public enum MotionToken: String, CaseIterable, Hashable, Sendable {
    case press
    case select
    case tab
    case appear
    case celebrate
    case number
    case draw
    case idle
    case timerActive
}

/// Platform-neutral animation curve resolved by `MotionResolver`.
public enum ResolvedMotionCurve: Equatable, Sendable {
    case spring(duration: Double, bounce: Double)
    case easeInOut(duration: Double)
    case easeOut(duration: Double)
    case crossfade(duration: Double)
    case none
}

/// Resolved ADR-024 motion parameters for a token, Reduce Motion setting, and local clock hour.
public struct ResolvedMotion: Equatable, Sendable {
    public let token: MotionToken
    public let curve: ResolvedMotionCurve
    public let isNightCalm: Bool
    public let reduceMotion: Bool
    public let staggerStepSeconds: Double
    public let allowsIdleBreathe: Bool
    public let repeatingPeriodSeconds: Double?

    public var springBounce: Double? {
        guard case .spring(_, let bounce) = curve else { return nil }
        return bounce
    }

    public var scaleOnPress: Double { (token == .press && !reduceMotion) ? 0.97 : 1.0 }
    public var opacityOnPress: Double { (token == .press && reduceMotion) ? 0.85 : 1.0 }
    public var contentOffsetPoints: Double { (token == .tab && !reduceMotion) ? 28.0 : 0.0 }
    public var maxStaggeredItems: Int { token == .appear ? 5 : 0 }
    public var allowsSymbolBounce: Bool { token == .tab && !reduceMotion }
    public var allowsNumericTransition: Bool { token == .number && !reduceMotion }
    public var allowsSymbolReplace: Bool { token == .celebrate && !reduceMotion }
    public var allowsIdleBlink: Bool { token == .idle && !reduceMotion }
    public var celebrateTotalMaxSeconds: Double { 0.7 }
    public var celebrateKeyframeScales: [Double] {
        (token == .celebrate && !reduceMotion) ? [1.0, 1.12, 0.98, 1.0] : [1.0]
    }
    public var timerActiveMinOpacity: Double { (token == .timerActive && !reduceMotion) ? 0.75 : 1.0 }
    public var idleBreatheMaxScale: Double { allowsIdleBreathe ? 1.02 : 1.0 }

    public func staggerDelay(forIndex index: Int) -> Double {
        guard staggerStepSeconds > 0, index > 0 else { return 0 }
        let bounded = maxStaggeredItems > 0 ? min(index, maxStaggeredItems - 1) : index
        return Double(bounded) * staggerStepSeconds
    }
}

/// Resolved ADR-025 floating Undo toast motion & drag physics contract.
public struct ToastMotionSpec: Equatable, Sendable {
    public let entryDelaySeconds: Double
    public let enterCurve: ResolvedMotionCurve
    public let exitCurve: ResolvedMotionCurve
    public let flickExitCurve: ResolvedMotionCurve
    public let snapBackCurve: ResolvedMotionCurve
    public let enterOffsetY: Double
    public let enterScale: Double
    public let dismissDragThresholdPoints: Double
    public let dismissVelocityThresholdPointsPerSecond: Double
    public let rubberBandCoefficient: Double
    public let rubberBandMaxPoints: Double

    public func rubberBandOffset(forRawDragY rawY: Double) -> Double {
        guard rawY < 0 else { return rawY }
        return -(rubberBandMaxPoints * (1.0 - exp(-abs(rawY) * rubberBandCoefficient / rubberBandMaxPoints)))
    }

    public func shouldDismissOnDragEnd(translationY: Double, velocityY: Double) -> Bool {
        translationY >= dismissDragThresholdPoints || velocityY > dismissVelocityThresholdPointsPerSecond
    }
}

/// Pure ADR-024 / ADR-025 motion policy resolver enforcing Kowalski frequency-gated curves,
/// bounce caps, Night Calm damping, and Reduce Motion fallbacks across Linux tests and iOS SwiftUI views.
public enum MotionResolver {
    public static let maxAllowedBounce: Double = 0.35
    public static let minRepeatingPeriodSeconds: Double = 2.0
    public static let nightCalmBounceMultiplier: Double = 0.5
    public static let nightCalmStartHour: Int = 21
    public static let nightCalmEndHour: Int = 7

    public static func isNightCalm(hour: Int) -> Bool {
        let normalized = ((hour % 24) + 24) % 24
        return normalized >= nightCalmStartHour || normalized < nightCalmEndHour
    }

    public static func isNightCalm(date: Date, timeZone: TimeZone) -> Bool {
        isNightCalm(hour: localHour(date, in: timeZone))
    }

    public static func isNightCalm(clock: any Clock) -> Bool { isNightCalm(date: clock.now, timeZone: clock.timeZone) }

    public static func resolve(_ token: MotionToken, reduceMotion: Bool, clock: any Clock) -> ResolvedMotion {
        resolve(token, reduceMotion: reduceMotion, date: clock.now, in: clock.timeZone)
    }

    public static func resolve(_ token: MotionToken, reduceMotion: Bool, date: Date, in timeZone: TimeZone)
        -> ResolvedMotion
    {
        resolve(token, reduceMotion: reduceMotion, hour: localHour(date, in: timeZone))
    }

    public static func resolveToast(reduceMotion: Bool, clock: any Clock) -> ToastMotionSpec {
        resolveToast(reduceMotion: reduceMotion, hour: localHour(clock.now, in: clock.timeZone))
    }

    public static func resolveToast(reduceMotion: Bool, hour: Int) -> ToastMotionSpec {
        let nightCalm = isNightCalm(hour: hour)
        let crossfade = ResolvedMotionCurve.crossfade(duration: 0.16)
        return ToastMotionSpec(
            entryDelaySeconds: reduceMotion ? 0 : 0.11,
            enterCurve: reduceMotion
                ? crossfade : .spring(duration: 0.35, bounce: dampedBounce(0.16, nightCalm: nightCalm)),
            exitCurve: reduceMotion ? crossfade : .easeOut(duration: 0.18),
            flickExitCurve: reduceMotion ? crossfade : .spring(duration: 0.22, bounce: 0.0),
            snapBackCurve: reduceMotion
                ? crossfade : .spring(duration: 0.25, bounce: dampedBounce(0.15, nightCalm: nightCalm)),
            enterOffsetY: reduceMotion ? 0 : 28.0,
            enterScale: reduceMotion ? 1.0 : 0.94,
            dismissDragThresholdPoints: 24.0,
            dismissVelocityThresholdPointsPerSecond: 110.0,
            rubberBandCoefficient: 0.55,
            rubberBandMaxPoints: 60.0
        )
    }

    private static func localHour(_ date: Date, in timeZone: TimeZone) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.component(.hour, from: date)
    }

    public static func resolve(_ token: MotionToken, reduceMotion: Bool, hour: Int) -> ResolvedMotion {
        let nightCalm = isNightCalm(hour: hour)
        let curve = reduceMotion ? reduceMotionCurve(for: token) : standardCurve(for: token, nightCalm: nightCalm)
        let idleBreathe = token == .idle && !reduceMotion && !nightCalm
        let stagger: Double =
            reduceMotion ? 0 : (token == .appear ? (nightCalm ? 0 : 0.04) : (token == .draw ? 0.03 : 0))
        let period: Double? = idleBreathe ? 3.2 : ((token == .timerActive && !reduceMotion) ? 2.4 : nil)
        return ResolvedMotion(
            token: token,
            curve: curve,
            isNightCalm: nightCalm,
            reduceMotion: reduceMotion,
            staggerStepSeconds: stagger,
            allowsIdleBreathe: idleBreathe,
            repeatingPeriodSeconds: period
        )
    }

    private static func dampedBounce(_ raw: Double, nightCalm: Bool) -> Double {
        let capped = min(max(raw, 0), maxAllowedBounce)
        return nightCalm ? capped * nightCalmBounceMultiplier : capped
    }

    private static func reduceMotionCurve(for token: MotionToken) -> ResolvedMotionCurve {
        switch token {
        case .select, .appear, .tab, .celebrate: return .crossfade(duration: 0.16)
        case .press, .number, .draw, .idle, .timerActive: return .none
        }
    }

    private static func standardCurve(for token: MotionToken, nightCalm: Bool) -> ResolvedMotionCurve {
        switch token {
        case .press: return .easeOut(duration: 0.08)
        case .select: return .spring(duration: 0.22, bounce: 0.0)
        case .tab: return .spring(duration: 0.42, bounce: dampedBounce(0.22, nightCalm: nightCalm))
        case .appear: return .spring(duration: 0.42, bounce: dampedBounce(0.18, nightCalm: nightCalm))
        case .celebrate: return .spring(duration: 0.35, bounce: dampedBounce(0.22, nightCalm: nightCalm))
        case .number: return .spring(duration: 0.28, bounce: 0.0)
        case .draw: return .easeOut(duration: 0.7)
        case .idle: return nightCalm ? .none : .easeInOut(duration: 3.2)
        case .timerActive: return .easeInOut(duration: 2.4)
        }
    }
}
