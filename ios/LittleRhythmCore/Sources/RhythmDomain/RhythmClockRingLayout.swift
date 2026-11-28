import Foundation

/// Pure coordinate and radius math for the 24-hour concentric 7-day radial clock (`CALM-UX-002`).
/// Shared between `RhythmClockCanvas`, `RhythmAnimatedSleepArc`, and `RhythmClockOverlayCanvas`
/// so animated sleep arcs always share the exact center and radius as their Canvas ring,
/// even when the enclosing `GeometryReader` proxy is non-square.
public struct RhythmClockRingLayout: Sendable, Equatable {
    public let side: Double
    public let centerX: Double
    public let centerY: Double
    public let labelMargin: Double
    public let outerRadius: Double
    public let innerHoleRadius: Double
    public let ringCount: Int
    public let ringStep: Double

    public init(containerWidth: Double, containerHeight: Double, ringCount: Int = 7) {
        let clampedRingCount = max(2, ringCount)
        let resolvedSide = max(0.0, min(containerWidth, containerHeight))
        let resolvedLabelMargin = max(24.0, resolvedSide * 0.09)
        let resolvedOuterRadius = max(48.0, (resolvedSide / 2.0) - resolvedLabelMargin)
        let resolvedInnerHoleRadius = max(44.0, resolvedOuterRadius * 0.46)
        let resolvedRingStep = (resolvedOuterRadius - resolvedInnerHoleRadius) / Double(clampedRingCount - 1)

        self.side = resolvedSide
        self.centerX = resolvedSide / 2.0
        self.centerY = resolvedSide / 2.0
        self.labelMargin = resolvedLabelMargin
        self.outerRadius = resolvedOuterRadius
        self.innerHoleRadius = resolvedInnerHoleRadius
        self.ringCount = clampedRingCount
        self.ringStep = resolvedRingStep
    }

    /// Returns the radius for `ringIndex` (`0` = outermost/today, `ringCount - 1` = innermost),
    /// clamping out-of-range indices to `0..<ringCount`.
    public func radius(forRingIndex index: Int) -> Double {
        let clampedIndex = min(max(0, index), ringCount - 1)
        return outerRadius - Double(clampedIndex) * ringStep
    }
}
