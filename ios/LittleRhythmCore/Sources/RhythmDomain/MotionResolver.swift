import Foundation

/// Named Build #1 "quiet & physical" motion tokens (`ADR-034`, Spec §4).
public enum MotionToken: String, CaseIterable, Hashable, Sendable {
    case press, select, tab, appear, sheet, celebrate, number, draw, idle, timerActive
}

/// Platform-neutral animation curve resolved by `MotionResolver`.
/// Intentionally omits `.easeIn` to enforce Spec §4 ("no `.easeIn` entrances").
public enum ResolvedMotionCurve: Equatable, Sendable {
    case spring(duration: Double, bounce: Double)
    case easeInOut(duration: Double)
    case easeOut(duration: Double)
    case crossfade(duration: Double)
    case none

    public var durationSeconds: Double {
        switch self {
        case .spring(let duration, _), .easeInOut(let duration), .easeOut(let duration), .crossfade(let duration):
            return duration
        case .none:
            return 0
        }
    }

    public var springBounce: Double? {
        guard case .spring(_, let bounce) = self else { return nil }
        return bounce
    }
}

/// Resolved Spec §4 motion parameters for a token, Reduce Motion setting, and local clock hour.
public struct ResolvedMotion: Equatable, Sendable {
    public let token: MotionToken
    public let curve: ResolvedMotionCurve
    public let exitCurve: ResolvedMotionCurve?
    public let tabPillCurve: ResolvedMotionCurve?
    public let entryDelaySeconds: Double
    public let isNightCalm: Bool
    public let reduceMotion: Bool
    public let staggerStepSeconds: Double
    public let allowsIdleBreathe: Bool
    public let repeatingPeriodSeconds: Double?

    public var springBounce: Double? { curve.springBounce }
    public var scaleOnPress: Double { (token == .press && !reduceMotion) ? (isNightCalm ? 0.98 : 0.97) : 1.0 }
    public var opacityOnPress: Double { (token == .press && reduceMotion) ? 0.88 : 1.0 }
    /// Spec §4: peer tabs never slide sideways.
    public var contentOffsetPoints: Double { 0.0 }
    public var maxStaggeredItems: Int { token == .appear ? 6 : 0 }
    /// Spec §4: tab switches use a quiet fade + zero-bounce pill slide.
    public var allowsSymbolBounce: Bool { false }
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

/// Resolved Spec §4 floating Undo toast motion & drag physics contract.
public struct ToastMotionSpec: Equatable, Sendable {
    public let entryDelaySeconds: Double
    public let enterCurve, exitCurve, flickExitCurve, snapBackCurve: ResolvedMotionCurve
    public let enterOffsetY, enterScale: Double
    public let dismissDragThresholdPoints, dismissVelocityThresholdPointsPerSecond: Double
    public let rubberBandCoefficient, rubberBandMaxPoints: Double

    public func rubberBandOffset(forRawDragY rawY: Double) -> Double {
        guard rawY < 0 else { return rawY }
        return -(rubberBandMaxPoints * (1.0 - exp(-abs(rawY) * rubberBandCoefficient / rubberBandMaxPoints)))
    }

    public func shouldDismissOnDragEnd(translationY: Double, velocityY: Double) -> Bool {
        translationY >= dismissDragThresholdPoints || velocityY > dismissVelocityThresholdPointsPerSecond
    }
}

/// Resolved Spec §4 asymmetric tab content opacity transition preventing double-exposed layouts.
public struct TabContentTransitionSpec: Equatable, Sendable {
    public let outgoingDurationSeconds: Double
    public let incomingDurationSeconds: Double
    public let incomingDelaySeconds: Double
    public let isAsymmetric: Bool

    public var totalDurationSeconds: Double {
        max(outgoingDurationSeconds, incomingDelaySeconds + incomingDurationSeconds)
    }
}

private struct TokenSpecEntry: Sendable {
    let day, night, reduceMotion: ResolvedMotionCurve
    var dayExit, nightExit, reduceMotionExit: ResolvedMotionCurve?
    var dayTabPill, nightTabPill, reduceMotionTabPill: ResolvedMotionCurve?
    var entryDelay: Double = 0
}

/// Pure `ADR-034` Spec §4 motion policy resolver enforcing quiet, physical curves,
/// `0 ms` save commits, Night Calm damping (`21:00–07:00`), and Reduce Motion fallbacks.
public enum MotionResolver {
    public static let maxAllowedBounce: Double = 0.35
    public static let minRepeatingPeriodSeconds: Double = 2.0
    public static let minEntranceScale: Double = 0.94
    public static let saveCommitDelaySeconds: Double = 0.0
    public static let nightCalmBounceMultiplier: Double = 0.5
    public static let nightCalmStartHour: Int = 21
    public static let nightCalmEndHour: Int = 7

    private static let reduceCrossfade = ResolvedMotionCurve.crossfade(duration: 0.16)

    private static let tokenTable: [MotionToken: TokenSpecEntry] = [
        .press: TokenSpecEntry(
            day: .easeOut(duration: 0.10), night: .easeOut(duration: 0.12), reduceMotion: .easeOut(duration: 0.10),
            dayExit: .spring(duration: 0.18, bounce: 0.0), nightExit: .spring(duration: 0.22, bounce: 0.0),
            reduceMotionExit: .easeOut(duration: 0.14)
        ),
        .select: TokenSpecEntry(
            day: .spring(duration: 0.22, bounce: 0.0), night: .spring(duration: 0.26, bounce: 0.0),
            reduceMotion: reduceCrossfade
        ),
        .tab: TokenSpecEntry(
            day: .crossfade(duration: 0.18), night: .crossfade(duration: 0.20), reduceMotion: reduceCrossfade,
            dayTabPill: .spring(duration: 0.25, bounce: 0.0), nightTabPill: .spring(duration: 0.28, bounce: 0.0),
            reduceMotionTabPill: reduceCrossfade
        ),
        .appear: TokenSpecEntry(
            day: .spring(duration: 0.42, bounce: 0.05), night: .spring(duration: 0.42, bounce: 0.0),
            reduceMotion: reduceCrossfade
        ),
        .sheet: TokenSpecEntry(
            day: .spring(duration: 0.42, bounce: 0.05), night: .spring(duration: 0.48, bounce: 0.0),
            reduceMotion: reduceCrossfade,
            dayExit: .spring(duration: 0.29, bounce: 0.0), nightExit: .spring(duration: 0.32, bounce: 0.0),
            reduceMotionExit: reduceCrossfade
        ),
        .celebrate: TokenSpecEntry(
            day: .spring(duration: 0.45, bounce: 0.25), night: .spring(duration: 0.50, bounce: 0.08),
            reduceMotion: reduceCrossfade
        ),
        .number: TokenSpecEntry(
            day: .spring(duration: 0.28, bounce: 0.0), night: .spring(duration: 0.32, bounce: 0.0),
            reduceMotion: reduceCrossfade, entryDelay: 0.06
        ),
        .draw: TokenSpecEntry(
            day: .spring(duration: 0.55, bounce: 0.0), night: .spring(duration: 0.60, bounce: 0.0),
            reduceMotion: reduceCrossfade
        ),
        .idle: TokenSpecEntry(day: .easeInOut(duration: 3.2), night: .none, reduceMotion: .none),
        .timerActive: TokenSpecEntry(
            day: .easeInOut(duration: 2.4), night: .easeInOut(duration: 2.4), reduceMotion: .none
        ),
    ]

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
        let enterBounce = nightCalm ? 0.08 : 0.16
        let exitDuration = nightCalm ? 0.26 : 0.24
        return ToastMotionSpec(
            entryDelaySeconds: reduceMotion ? 0 : 0.11,
            enterCurve: reduceMotion ? reduceCrossfade : .spring(duration: 0.35, bounce: enterBounce),
            exitCurve: reduceMotion ? reduceCrossfade : .spring(duration: exitDuration, bounce: 0.0),
            flickExitCurve: reduceMotion ? reduceCrossfade : .spring(duration: 0.22, bounce: 0.0),
            snapBackCurve: reduceMotion
                ? reduceCrossfade : .spring(duration: 0.25, bounce: dampedBounce(0.15, nightCalm: nightCalm)),
            enterOffsetY: reduceMotion ? 0 : 28.0,
            enterScale: reduceMotion ? 1.0 : minEntranceScale,
            dismissDragThresholdPoints: 24.0,
            dismissVelocityThresholdPointsPerSecond: 110.0,
            rubberBandCoefficient: 0.55,
            rubberBandMaxPoints: 60.0
        )
    }

    public static func resolveTabContentTransition(reduceMotion: Bool, clock: any Clock) -> TabContentTransitionSpec {
        resolveTabContentTransition(reduceMotion: reduceMotion, hour: localHour(clock.now, in: clock.timeZone))
    }

    public static func resolveTabContentTransition(reduceMotion: Bool, hour: Int) -> TabContentTransitionSpec {
        if reduceMotion {
            return TabContentTransitionSpec(
                outgoingDurationSeconds: 0.16, incomingDurationSeconds: 0.16,
                incomingDelaySeconds: 0.0, isAsymmetric: false
            )
        }
        let nightCalm = isNightCalm(hour: hour)
        return TabContentTransitionSpec(
            outgoingDurationSeconds: nightCalm ? 0.08 : 0.07,
            incomingDurationSeconds: nightCalm ? 0.12 : 0.11,
            incomingDelaySeconds: nightCalm ? 0.06 : 0.05,
            isAsymmetric: true
        )
    }

    public static func resolve(_ token: MotionToken, reduceMotion: Bool, hour: Int) -> ResolvedMotion {
        let nightCalm = isNightCalm(hour: hour)
        let entry = tokenTable[token]
        let curve = selectCurve(entry: entry, nightCalm: nightCalm, reduceMotion: reduceMotion)
        let exitCurve = selectExitCurve(entry: entry, nightCalm: nightCalm, reduceMotion: reduceMotion)
        let pillCurve = selectTabPillCurve(entry: entry, nightCalm: nightCalm, reduceMotion: reduceMotion)
        let idleBreathe = token == .idle && !reduceMotion && !nightCalm
        let stagger = resolveStagger(for: token, nightCalm: nightCalm, reduceMotion: reduceMotion)
        let period: Double? = idleBreathe ? 3.2 : ((token == .timerActive && !reduceMotion) ? 2.4 : nil)
        return ResolvedMotion(
            token: token, curve: curve, exitCurve: exitCurve, tabPillCurve: pillCurve,
            entryDelaySeconds: reduceMotion ? 0 : (entry?.entryDelay ?? 0),
            isNightCalm: nightCalm, reduceMotion: reduceMotion, staggerStepSeconds: stagger,
            allowsIdleBreathe: idleBreathe, repeatingPeriodSeconds: period
        )
    }

    private static func localHour(_ date: Date, in timeZone: TimeZone) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        return calendar.component(.hour, from: date)
    }

    private static func selectCurve(
        entry: TokenSpecEntry?, nightCalm: Bool, reduceMotion: Bool
    ) -> ResolvedMotionCurve {
        guard let entry else { return .none }
        return reduceMotion ? entry.reduceMotion : (nightCalm ? entry.night : entry.day)
    }

    private static func selectExitCurve(
        entry: TokenSpecEntry?, nightCalm: Bool, reduceMotion: Bool
    ) -> ResolvedMotionCurve? {
        guard let entry else { return nil }
        return reduceMotion ? entry.reduceMotionExit : (nightCalm ? entry.nightExit : entry.dayExit)
    }

    private static func selectTabPillCurve(
        entry: TokenSpecEntry?, nightCalm: Bool, reduceMotion: Bool
    ) -> ResolvedMotionCurve? {
        guard let entry else { return nil }
        return reduceMotion ? entry.reduceMotionTabPill : (nightCalm ? entry.nightTabPill : entry.dayTabPill)
    }

    private static func resolveStagger(for token: MotionToken, nightCalm: Bool, reduceMotion: Bool) -> Double {
        guard !reduceMotion else { return 0 }
        if token == .appear { return nightCalm ? 0 : 0.04 }
        return token == .draw ? 0.03 : 0
    }

    private static func dampedBounce(_ raw: Double, nightCalm: Bool) -> Double {
        let capped = min(max(raw, 0), maxAllowedBounce)
        return nightCalm ? capped * nightCalmBounceMultiplier : capped
    }
}
