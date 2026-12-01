import Foundation

/// Pure Concept C 24-hour ring layout metrics (`ADR-034`, Spec §6.2):
/// ring diameter `240–272 pt`, stroke `16–20 pt`, track opacity `18–22%`,
/// and scrub readout floating `44–56 pt` above the thumb.
public struct RhythmConceptCRingMetrics: Equatable, Sendable {
    public static let minDiameter: Double = 240.0
    public static let maxDiameter: Double = 272.0
    public static let strokeWidth: Double = 18.0
    public static let trackOpacity: Double = 0.20
    public static let nightTrackOpacity: Double = 0.28
    public static let futureTrackOpacity: Double = 0.08
    public static let floatingReadoutOffsetY: Double = 50.0
    public static let outerMarginForLabels: Double = 44.0

    public let canvasSide: Double
    public let centerX: Double
    public let centerY: Double
    public let ringDiameter: Double
    public let ringRadius: Double
    public let strokeWidth: Double
    public let feedOrbitRadius: Double
    public let diaperInnerRadius: Double
    public let diaperOuterRadius: Double
    public let cardinalLabelRadius: Double
    public let centerHoleDiameter: Double

    public init(availableWidth: Double) {
        let safeWidth = max(0.0, availableWidth)
        let maxFittableDiameter = max(140.0, safeWidth - Self.outerMarginForLabels * 2.0)
        let resolvedDiameter =
            safeWidth >= Self.minDiameter + Self.outerMarginForLabels * 2.0
            ? min(Self.maxDiameter, max(Self.minDiameter, maxFittableDiameter))
            : maxFittableDiameter
        let radius = resolvedDiameter / 2.0
        let stroke = Self.strokeWidth
        let feedOrbit = radius + (stroke / 2.0) + 7.5
        let diaperOuter = radius - (stroke / 2.0) - 2.0
        let diaperInner = diaperOuter - 5.5
        let labelRadius = feedOrbit + 14.5
        let side = resolvedDiameter + Self.outerMarginForLabels * 2.0

        self.canvasSide = side
        self.centerX = side / 2.0
        self.centerY = side / 2.0
        self.ringDiameter = resolvedDiameter
        self.ringRadius = radius
        self.strokeWidth = stroke
        self.feedOrbitRadius = feedOrbit
        self.diaperInnerRadius = diaperInner
        self.diaperOuterRadius = diaperOuter
        self.cardinalLabelRadius = labelRadius
        self.centerHoleDiameter = max(108.0, (diaperInner - 8.0) * 2.0)
    }

    public var innerTouchRadius: Double { max(24.0, (centerHoleDiameter / 2.0) + 2.0) }
    public var outerTouchRadius: Double { feedOrbitRadius + 20.0 }

    public func isWithinRingTouchBand(pointX: Double, pointY: Double) -> Bool {
        let dist = hypot(pointX - centerX, pointY - centerY)
        return dist >= innerTouchRadius && dist <= outerTouchRadius
    }

    /// Computes the center point for the floating scrub readout `50 pt` (`44–56 pt`) from the thumb,
    /// floating above the thumb everywhere except near the top `00:00` edge where it flips `50 pt`
    /// below so the readout never drops beneath the user's thumb or clips at screen edges.
    public func floatingReadoutPosition(
        thumbX: Double,
        thumbY: Double,
        pillWidth: Double = 164.0,
        pillHeight: Double = 32.0
    ) -> (x: Double, y: Double) {
        let halfW = pillWidth / 2.0
        let clampedX = min(max(thumbX, halfW + 8.0), max(halfW + 8.0, canvasSide - halfW - 8.0))
        let minY = (pillHeight / 2.0) + 4.0
        let aboveY = thumbY - Self.floatingReadoutOffsetY
        let resolvedY = aboveY >= minY ? aboveY : (thumbY + Self.floatingReadoutOffsetY)
        return (x: clampedX, y: resolvedY)
    }
}

/// Output of a single scrub gesture update against a `RhythmConceptCSnapshot`.
public struct RhythmScrubUpdate: Equatable, Sendable {
    public let minuteOfDay: Double
    public let event: RhythmConceptCEventRef?
    /// `true` strictly once when crossing into a non-nil event distinct from the previously crossed event.
    public let didCrossIntoEvent: Bool
}

/// Stateful pure detector ensuring `selectTick` fires only on event crossings (never on empty track).
public struct RhythmScrubCrossDetector: Equatable, Sendable {
    public private(set) var activeEventId: String?

    public init() {}

    public mutating func update(
        atMinute minute: Double,
        in snapshot: RhythmConceptCSnapshot,
        pointToleranceMinutes: Double = 14.0,
        arcToleranceMinutes: Double = 6.0
    ) -> RhythmScrubUpdate {
        let normalized = RhythmConceptCGeometry.normalizeMinute(minute)
        let hit = RhythmConceptCGeometry.hitTestEvent(
            atMinute: normalized,
            in: snapshot,
            pointToleranceMinutes: pointToleranceMinutes,
            arcToleranceMinutes: arcToleranceMinutes
        )
        let nextId = hit?.id
        let crossed = (nextId != nil && nextId != activeEventId)
        activeEventId = nextId
        return RhythmScrubUpdate(minuteOfDay: normalized, event: hit, didCrossIntoEvent: crossed)
    }

    public mutating func reset() {
        activeEventId = nil
    }
}

/// Pure circular geometry, hit-testing, and coordinate math for Concept C rings.
public enum RhythmConceptCGeometry {
    public static func normalizeMinute(_ minute: Double) -> Double {
        let remainder = minute.truncatingRemainder(dividingBy: 1440.0)
        return remainder < 0 ? remainder + 1440.0 : remainder
    }

    /// Maps local minute-of-day (`0` = `00:00` at 12 o'clock) to radians clockwise.
    public static func radians(forMinute minute: Double) -> Double {
        (-.pi / 2.0) + (minute / 1440.0) * 2.0 * .pi
    }

    /// Computes a point on a circle of `radius` around `(centerX, centerY)` for a local `minute`.
    public static func pointOnCircle(
        centerX: Double, centerY: Double, radius: Double, minute: Double
    ) -> (x: Double, y: Double) {
        let rad = radians(forMinute: minute)
        return (x: centerX + cos(rad) * radius, y: centerY + cos(rad - (.pi / 2.0)) * radius)
    }

    /// Converts a touch/point `(pointX, pointY)` around `(centerX, centerY)` into a local minute `[0, 1440)`.
    public static func minute(forPointX pointX: Double, pointY: Double, centerX: Double, centerY: Double) -> Double {
        let angle = atan2(pointY - centerY, pointX - centerX) + (.pi / 2.0)
        let normalized = angle < 0 ? angle + (2.0 * .pi) : angle
        return normalizeMinute((normalized / (2.0 * .pi)) * 1440.0)
    }

    public static func circularMinuteDistance(_ lhs: Double, _ rhs: Double) -> Double {
        let diff = abs(normalizeMinute(lhs) - normalizeMinute(rhs))
        return min(diff, 1440.0 - diff)
    }

    public static func midpointMinute(startMinute: Double, endMinute: Double, wrapsMidnight: Bool) -> Double {
        let span = wrapsMidnight ? ((1440.0 - startMinute) + endMinute) : max(0.0, endMinute - startMinute)
        return normalizeMinute(startMinute + span / 2.0)
    }

    public static func sleepBlock(
        _ block: RhythmConceptCSleepBlock,
        containsMinute minute: Double,
        toleranceMinutes: Double = 6.0
    ) -> Bool {
        let target = normalizeMinute(minute)
        let inCore: Bool
        if block.wrapsMidnight {
            inCore = target >= block.startMinute || target <= block.endMinute
        } else {
            inCore = target >= block.startMinute && target <= block.endMinute
        }
        if inCore { return true }
        return circularMinuteDistance(target, block.startMinute) <= toleranceMinutes
            || circularMinuteDistance(target, block.endMinute) <= toleranceMinutes
    }

    /// Resolves the most specific event under `minute`: closest feed dot or diaper tick first,
    /// then any matching sleep block (supporting midnight-wrapped arcs).
    public static func hitTestEvent(
        atMinute minute: Double,
        in snapshot: RhythmConceptCSnapshot,
        pointToleranceMinutes: Double = 14.0,
        arcToleranceMinutes: Double = 6.0
    ) -> RhythmConceptCEventRef? {
        let target = normalizeMinute(minute)
        var closestPoint: (ref: RhythmConceptCEventRef, distance: Double)?

        for feed in snapshot.feedMarkers {
            let dist = circularMinuteDistance(target, feed.minuteOfDay)
            if dist <= pointToleranceMinutes, closestPoint == nil || dist < (closestPoint?.distance ?? .infinity) {
                closestPoint = (.feed(feed), dist)
            }
        }
        for diaper in snapshot.diaperMarkers {
            let dist = circularMinuteDistance(target, diaper.minuteOfDay)
            if dist <= pointToleranceMinutes, closestPoint == nil || dist < (closestPoint?.distance ?? .infinity) {
                closestPoint = (.diaper(diaper), dist)
            }
        }
        if let closestPoint { return closestPoint.ref }

        for block in snapshot.sleepBlocks where sleepBlock(block, containsMinute: target, toleranceMinutes: 0.0) {
            return .sleep(block)
        }
        var closestEdgeBlock: (block: RhythmConceptCSleepBlock, distance: Double)?
        for block in snapshot.sleepBlocks
        where sleepBlock(block, containsMinute: target, toleranceMinutes: arcToleranceMinutes) {
            let dist = min(
                circularMinuteDistance(target, block.startMinute),
                circularMinuteDistance(target, block.endMinute)
            )
            if closestEdgeBlock == nil || dist < (closestEdgeBlock?.distance ?? .infinity) {
                closestEdgeBlock = (block, dist)
            }
        }
        return closestEdgeBlock.map { .sleep($0.block) }
    }
}
