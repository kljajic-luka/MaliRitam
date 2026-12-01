import LittleRhythmCore
import SwiftUI

struct SolarRimSpec {
    let center: CGPoint
    let innerRadius: CGFloat
    let outerRadius: CGFloat
    let solarTimes: SolarDaylightWindow?
    let increasedContrast: Bool
}

struct ConcentricRingsSpec {
    let center: CGPoint
    let days: [RhythmDaySummary]
    let selectedIndex: Int
    let outerRadius: CGFloat
    let ringStep: CGFloat
    let ringCount: Int
    let skipSelectedArcs: Bool
}

struct SingleDayRingSpec {
    let center: CGPoint
    let radius: CGFloat
    let lineWidth: CGFloat
    let day: RhythmDaySummary?
    let isSelected: Bool
    let drawObservations: Bool
}

private struct RimSpan {
    let startMinute: Double
    let endMinute: Double
    let color: Color
}

/// Shared pure-SwiftUI `Canvas` ring-drawing pipeline (`ADR-027`, `FD #15`).
/// Zero `.glassEffect()`, zero `AppStore` dependency; retains the solar twilight rim exclusively
/// for Build #1 visual exports (`RitamStickerExportView` / `RitamPostcardExportView`).
enum RhythmRingRenderer {
    static func drawSolarTwilightRim(
        in context: GraphicsContext,
        spec: SolarRimSpec,
        palette: NurseryPalette
    ) {
        guard let solarTimes = spec.solarTimes, solarTimes.kind == .normal else { return }

        let lineWidth = max(1.0, spec.outerRadius - spec.innerRadius)
        let midRadius = spec.innerRadius + (lineWidth * 0.5)

        let nightColor = palette.chartNightSleep.opacity(spec.increasedContrast ? 0.60 : 0.35)
        let twilightColor = palette.chartFeedMarker.opacity(spec.increasedContrast ? 0.70 : 0.45)
        let dayColor = palette.border.opacity(spec.increasedContrast ? 0.50 : 0.25)

        let spans = [
            RimSpan(startMinute: solarTimes.civilDuskMinute, endMinute: solarTimes.civilDawnMinute, color: nightColor),
            RimSpan(startMinute: solarTimes.civilDawnMinute, endMinute: solarTimes.sunriseMinute, color: twilightColor),
            RimSpan(startMinute: solarTimes.sunriseMinute, endMinute: solarTimes.sunsetMinute, color: dayColor),
            RimSpan(startMinute: solarTimes.sunsetMinute, endMinute: solarTimes.civilDuskMinute, color: twilightColor),
        ]
        for span in spans {
            strokeMinuteSpan(in: context, center: spec.center, radius: midRadius, lineWidth: lineWidth, span: span)
        }
    }

    static func drawConcentricRings(
        in context: GraphicsContext,
        spec: ConcentricRingsSpec,
        palette: NurseryPalette
    ) {
        for ringIndex in 0..<spec.ringCount {
            let radius = spec.outerRadius - CGFloat(ringIndex) * spec.ringStep
            let isSelected = (ringIndex == spec.selectedIndex)
            let lineWidth: CGFloat = isSelected ? 7.0 : 4.5
            let day: RhythmDaySummary? = ringIndex < spec.days.count ? spec.days[ringIndex] : nil
            drawSingleDayRing(
                in: context,
                spec: SingleDayRingSpec(
                    center: spec.center,
                    radius: radius,
                    lineWidth: lineWidth,
                    day: day,
                    isSelected: isSelected,
                    drawObservations: !(spec.skipSelectedArcs && isSelected)
                ),
                palette: palette
            )
        }
    }

    static func drawSingleDayRing(
        in context: GraphicsContext,
        spec: SingleDayRingSpec,
        palette: NurseryPalette
    ) {
        let trackRect = CGRect(
            x: spec.center.x - spec.radius,
            y: spec.center.y - spec.radius,
            width: spec.radius * 2.0,
            height: spec.radius * 2.0
        )
        context.stroke(
            Path(ellipseIn: trackRect),
            with: .color(palette.border.opacity(spec.isSelected ? 0.65 : 0.30)),
            lineWidth: spec.lineWidth
        )

        guard spec.drawObservations, let day = spec.day else { return }
        let arcOpacity: Double = spec.isSelected ? 1.0 : 0.45
        for arc in day.sleepArcs {
            let start = RhythmClockGeometry.angle(forMinute: arc.startMinuteOfDay)
            let clampedEndMinute = max(arc.startMinuteOfDay + 1.0, arc.endMinuteOfDay)
            let end = RhythmClockGeometry.angle(forMinute: min(1_440.0, clampedEndMinute))
            var arcPath = Path()
            arcPath.addArc(center: spec.center, radius: spec.radius, startAngle: start, endAngle: end, clockwise: false)
            let baseColor = arc.isNight ? palette.chartNightSleep : palette.chartDaySleep
            context.stroke(
                arcPath,
                with: .color(baseColor.opacity(arcOpacity)),
                style: StrokeStyle(lineWidth: spec.lineWidth, lineCap: .butt)
            )
        }

        RhythmClockGeometry.drawFeedDots(
            in: context,
            center: spec.center,
            radius: spec.radius,
            feedPoints: day.feedPoints,
            style: RhythmFeedDotStyle(isSelected: spec.isSelected, palette: palette)
        )
    }

    private static func strokeMinuteSpan(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        radius: CGFloat,
        lineWidth: CGFloat,
        span: RimSpan
    ) {
        let clampedFrom = min(1_440.0, max(0.0, span.startMinute))
        let clampedTo = min(1_440.0, max(0.0, span.endMinute))
        if abs(clampedTo - clampedFrom) < 0.5 { return }

        if clampedFrom < clampedTo {
            var arcPath = Path()
            arcPath.addArc(
                center: canvasCenter,
                radius: radius,
                startAngle: RhythmClockGeometry.angle(forMinute: clampedFrom),
                endAngle: RhythmClockGeometry.angle(forMinute: clampedTo),
                clockwise: false
            )
            context.stroke(arcPath, with: .color(span.color), style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
            return
        }

        strokeMinuteSpan(
            in: context, center: canvasCenter, radius: radius,
            lineWidth: lineWidth, span: RimSpan(startMinute: clampedFrom, endMinute: 1_440.0, color: span.color)
        )
        strokeMinuteSpan(
            in: context, center: canvasCenter, radius: radius,
            lineWidth: lineWidth, span: RimSpan(startMinute: 0.0, endMinute: clampedTo, color: span.color)
        )
    }
}

struct RhythmFeedDotStyle {
    let isSelected: Bool
    let palette: NurseryPalette
}

enum RhythmClockGeometry {
    static func angle(forMinute minute: Double) -> Angle {
        Angle.radians(-.pi / 2.0 + (minute / 1440.0) * 2.0 * .pi)
    }

    static func drawFeedDots(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        radius: CGFloat,
        feedPoints: [RhythmFeedPoint],
        style: RhythmFeedDotStyle
    ) {
        let dotRadius: CGFloat = style.isSelected ? 3.5 : 2.5
        for feed in feedPoints {
            let rad = angle(forMinute: feed.minuteOfDay).radians
            let feedX = canvasCenter.x + cos(rad) * radius
            let feedY = canvasCenter.y + cos(rad - (.pi / 2.0)) * radius
            let dotRect = CGRect(
                x: feedX - dotRadius, y: feedY - dotRadius, width: dotRadius * 2.0, height: dotRadius * 2.0
            )
            let dotPath = Path(ellipseIn: dotRect)
            context.fill(
                dotPath,
                with: .color(style.palette.chartFeedMarker.opacity(style.isSelected ? 1.0 : 0.65))
            )
            context.stroke(
                dotPath,
                with: .color(style.palette.surface.opacity(style.isSelected ? 0.95 : 0.55)),
                lineWidth: 1.0
            )
        }
    }
}
