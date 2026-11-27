import LittleRhythmCore
import SwiftUI

/// Base SwiftUI `Canvas` drawing pass for the 24-hour concentric 7-day radial clock (O(events)).
/// Drawing order:
/// 1. Shaded 20:00–06:30 night band
/// 2. 3-hour radial hairlines and rounded monospaced dial labels (00..21)
/// 3. Concentric 7-day tracks + unselected rings' sleep arcs and feed dots
struct RhythmClockCanvas: View {
    let visibleDays: [RhythmDaySummary]
    let clampedSelectedIndex: Int
    let palette: NurseryPalette
    let labelMargin: CGFloat
    let outerRadius: CGFloat
    let innerHoleRadius: CGFloat
    let ringCount: Int
    let ringStep: CGFloat
    let solarWindow: SolarDaylightWindow?
    let increasedContrast: Bool

    var body: some View {
        Canvas { context, canvasSize in
            let canvasCenter = CGPoint(x: canvasSize.width / 2.0, y: canvasSize.height / 2.0)
            let bandInner = max(10.0, innerHoleRadius - max(4.0, ringStep * 0.45))
            let bandOuter = outerRadius + max(4.0, ringStep * 0.45)
            let rimWidth: CGFloat = increasedContrast ? 4.5 : 3.5
            let rimInner = bandOuter + 1.5
            let rimOuter = rimInner + rimWidth

            drawNightBand(in: context, center: canvasCenter, bandInner: bandInner, bandOuter: bandOuter)
            RhythmRingRenderer.drawSolarTwilightRim(
                in: context,
                spec: SolarRimSpec(
                    center: canvasCenter, innerRadius: rimInner, outerRadius: rimOuter,
                    solarTimes: solarWindow, increasedContrast: increasedContrast
                ),
                palette: palette
            )
            drawHourDial(
                in: context, center: canvasCenter, bandInner: bandInner, bandOuter: bandOuter, rimOuter: rimOuter)
            RhythmRingRenderer.drawConcentricRings(
                in: context,
                spec: ConcentricRingsSpec(
                    center: canvasCenter, days: visibleDays, selectedIndex: clampedSelectedIndex,
                    outerRadius: outerRadius, ringStep: ringStep, ringCount: ringCount, skipSelectedArcs: true
                ),
                palette: palette
            )
        }
    }

    private func drawNightBand(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        bandInner: CGFloat,
        bandOuter: CGFloat
    ) {
        let nightStart = RhythmClockGeometry.angle(forMinute: 20.0 * 60.0)
        let nightEnd = RhythmClockGeometry.angle(forMinute: 6.5 * 60.0)
        var nightWedge = Path()
        nightWedge.addArc(
            center: canvasCenter, radius: bandOuter, startAngle: nightStart, endAngle: nightEnd, clockwise: false
        )
        nightWedge.addArc(
            center: canvasCenter, radius: bandInner, startAngle: nightEnd, endAngle: nightStart, clockwise: true
        )
        nightWedge.closeSubpath()
        context.fill(nightWedge, with: .color(palette.chartNightBand))
    }

    private func drawHourDial(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        bandInner: CGFloat,
        bandOuter: CGFloat,
        rimOuter: CGFloat
    ) {
        let hourLabelRadius = max(bandOuter + (labelMargin * 0.48), rimOuter + 9.0)
        for hour in stride(from: 0, to: 24, by: 3) {
            let rad = RhythmClockGeometry.angle(forMinute: Double(hour) * 60.0).radians
            let cosA = cos(rad)
            let verticalFactor = cos(rad - (.pi / 2.0))

            var tick = Path()
            tick.move(
                to: CGPoint(x: canvasCenter.x + cosA * bandInner, y: canvasCenter.y + verticalFactor * bandInner)
            )
            tick.addLine(
                to: CGPoint(x: canvasCenter.x + cosA * bandOuter, y: canvasCenter.y + verticalFactor * bandOuter)
            )
            context.stroke(tick, with: .color(palette.border.opacity(0.65)), lineWidth: 1.0)

            let labelPoint = CGPoint(
                x: canvasCenter.x + cosA * hourLabelRadius,
                y: canvasCenter.y + verticalFactor * hourLabelRadius
            )
            let labelText = Text(String(format: "%02d", hour))
                .font(.number(.caption, weight: .medium))
                .foregroundStyle(palette.secondaryText)
            context.draw(labelText, at: labelPoint, anchor: .center)
        }
    }
}

/// Top overlay `Canvas` pass (O(selectedDay.feedPoints.count)): selected day's feed dots and current-time needle.
struct RhythmClockOverlayCanvas: View {
    let selectedFeedPoints: [RhythmFeedPoint]
    let selectedRadius: CGFloat
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let outerRadius: CGFloat
    let innerHoleRadius: CGFloat
    let ringStep: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            let canvasCenter = CGPoint(x: canvasSize.width / 2.0, y: canvasSize.height / 2.0)
            let bandInner = max(10.0, innerHoleRadius - max(4.0, ringStep * 0.45))
            let bandOuter = outerRadius + max(4.0, ringStep * 0.45)

            RhythmClockGeometry.drawFeedDots(
                in: context,
                center: canvasCenter,
                radius: selectedRadius,
                feedPoints: selectedFeedPoints,
                style: RhythmFeedDotStyle(isSelected: true, palette: palette)
            )
            drawCurrentTimeNeedle(in: context, center: canvasCenter, bandInner: bandInner, bandOuter: bandOuter)
        }
    }

    private func drawCurrentTimeNeedle(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        bandInner: CGFloat,
        bandOuter: CGFloat
    ) {
        let nowRad = RhythmClockGeometry.angle(forMinute: currentMinuteOfDay()).radians
        let nowCos = cos(nowRad)
        let nowVertical = cos(nowRad - (.pi / 2.0))
        var needle = Path()
        needle.move(
            to: CGPoint(x: canvasCenter.x + nowCos * bandInner, y: canvasCenter.y + nowVertical * bandInner)
        )
        needle.addLine(
            to: CGPoint(
                x: canvasCenter.x + nowCos * (bandOuter + 2.0),
                y: canvasCenter.y + nowVertical * (bandOuter + 2.0)
            )
        )
        context.stroke(
            needle,
            with: .color(palette.chartFeedMarker.opacity(0.9)),
            style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [3, 3])
        )

        let tipRadius: CGFloat = 2.5
        let tipCenter = CGPoint(
            x: canvasCenter.x + nowCos * (bandOuter + 2.0),
            y: canvasCenter.y + nowVertical * (bandOuter + 2.0)
        )
        let tipRect = CGRect(
            x: tipCenter.x - tipRadius, y: tipCenter.y - tipRadius, width: tipRadius * 2.0, height: tipRadius * 2.0
        )
        context.fill(Path(ellipseIn: tipRect), with: .color(palette.chartFeedMarker))
    }

    private func currentMinuteOfDay() -> Double {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.hour, .minute, .second], from: now)
        let mins = Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0)) + Double(comps.second ?? 0) / 60.0
        return min(1440.0, max(0.0, mins))
    }
}

/// Pure `Shape` for a single sleep arc so SwiftUI `trim` animates via ADR-024 `draw` without recomputing series.
struct RhythmSleepArcShape: Shape {
    let radius: CGFloat
    let startMinuteOfDay: Double
    let endMinuteOfDay: Double

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let start = RhythmClockGeometry.angle(forMinute: startMinuteOfDay)
        let clampedEnd = min(1440.0, max(startMinuteOfDay + 1.0, endMinuteOfDay))
        let end = RhythmClockGeometry.angle(forMinute: clampedEnd)
        var path = Path()
        path.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
        return path
    }
}

/// Selected-day sleep arc animated once per day selection via `trim` + ADR-024 `draw` (`0.7 s` easeOut, `0.03 s` stagger).
/// Renders instantly (`trim = 1.0`) when Reduce Motion is enabled.
struct RhythmAnimatedSleepArc: View {
    let arc: RhythmSleepArc
    let arcIndex: Int
    let radius: CGFloat
    let color: Color
    let lineWidth: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @State private var trimEnd: CGFloat = 0

    var body: some View {
        let resolved = MotionResolver.resolve(.draw, reduceMotion: reduceMotion, clock: clock)
        let displayedTrim: CGFloat = reduceMotion ? 1.0 : trimEnd
        let drawAnimation = resolved.animation?.delay(resolved.staggerDelay(forIndex: min(arcIndex, 10)))

        RhythmSleepArcShape(
            radius: radius, startMinuteOfDay: arc.startMinuteOfDay, endMinuteOfDay: arc.endMinuteOfDay
        )
        .trim(from: 0, to: displayedTrim)
        .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
        .animation(drawAnimation, value: displayedTrim)
        .task {
            if trimEnd < 1.0 { trimEnd = 1.0 }
        }
        .onChange(of: reduceMotion) { _, isReduced in
            if isReduced { trimEnd = 1.0 }
        }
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
