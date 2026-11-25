import LittleRhythmCore
import SwiftUI

/// Pure SwiftUI `Canvas` drawing pass for the 24-hour concentric 7-day radial clock.
/// Drawing order (preserved strictly):
/// 1. Shaded 20:00–06:30 night band
/// 2. 3-hour radial hairlines and dial labels (00..21)
/// 3. Concentric 7-day tracks, sleep arcs, and feed dots (outermost ring 0 to innermost ring 6)
/// 4. Current-time dashed needle and tip dot
struct RhythmClockCanvas: View {
    let visibleDays: [RhythmDaySummary]
    let clampedSelectedIndex: Int
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let labelMargin: CGFloat
    let outerRadius: CGFloat
    let innerHoleRadius: CGFloat
    let ringCount: Int
    let ringStep: CGFloat

    var body: some View {
        Canvas { context, canvasSize in
            let canvasCenter = CGPoint(x: canvasSize.width / 2.0, y: canvasSize.height / 2.0)
            let bandInner = max(10.0, innerHoleRadius - max(4.0, ringStep * 0.45))
            let bandOuter = outerRadius + max(4.0, ringStep * 0.45)

            // 1. Subtle shaded 20:00–06:30 night band
            drawNightBand(in: context, center: canvasCenter, bandInner: bandInner, bandOuter: bandOuter)

            // 2. 3-hour radial hairlines and dial labels (00, 03, 06, 09, 12, 15, 18, 21)
            drawHourDial(in: context, center: canvasCenter, bandInner: bandInner, bandOuter: bandOuter)

            // 3. Concentric 7-day tracks, sleep arcs, and feed dots
            drawConcentricRings(in: context, center: canvasCenter)

            // 4. Current-time dashed needle
            drawCurrentTimeNeedle(in: context, center: canvasCenter, bandInner: bandInner, bandOuter: bandOuter)
        }
    }

    private func drawNightBand(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        bandInner: CGFloat,
        bandOuter: CGFloat
    ) {
        let nightStart = angle(forMinute: 20.0 * 60.0)
        let nightEnd = angle(forMinute: 6.5 * 60.0)
        var nightWedge = Path()
        nightWedge.addArc(
            center: canvasCenter,
            radius: bandOuter,
            startAngle: nightStart,
            endAngle: nightEnd,
            clockwise: false
        )
        nightWedge.addArc(
            center: canvasCenter,
            radius: bandInner,
            startAngle: nightEnd,
            endAngle: nightStart,
            clockwise: true
        )
        nightWedge.closeSubpath()
        context.fill(nightWedge, with: .color(palette.chartNightBand))
    }

    private func drawHourDial(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        bandInner: CGFloat,
        bandOuter: CGFloat
    ) {
        let hourLabelRadius = bandOuter + (labelMargin * 0.48)
        for hour in stride(from: 0, to: 24, by: 3) {
            let rad = angle(forMinute: Double(hour) * 60.0).radians
            let cosA = cos(rad)
            let verticalFactor = cos(rad - (.pi / 2.0))

            var tick = Path()
            tick.move(
                to: CGPoint(
                    x: canvasCenter.x + cosA * bandInner,
                    y: canvasCenter.y + verticalFactor * bandInner
                )
            )
            tick.addLine(
                to: CGPoint(
                    x: canvasCenter.x + cosA * bandOuter,
                    y: canvasCenter.y + verticalFactor * bandOuter
                )
            )
            context.stroke(tick, with: .color(palette.border.opacity(0.65)), lineWidth: 1.0)

            let labelPoint = CGPoint(
                x: canvasCenter.x + cosA * hourLabelRadius,
                y: canvasCenter.y + verticalFactor * hourLabelRadius
            )
            let labelText = Text(String(format: "%02d", hour))
                .font(.caption.monospacedDigit())
                .foregroundStyle(palette.secondaryText)
            context.draw(labelText, at: labelPoint, anchor: .center)
        }
    }

    private func drawConcentricRings(in context: GraphicsContext, center canvasCenter: CGPoint) {
        for ringIndex in 0..<ringCount {
            let radius = outerRadius - CGFloat(ringIndex) * ringStep
            let isSelected = (ringIndex == clampedSelectedIndex)
            let lineWidth: CGFloat = isSelected ? 7.0 : 4.5

            let trackRect = CGRect(
                x: canvasCenter.x - radius,
                y: canvasCenter.y - radius,
                width: radius * 2.0,
                height: radius * 2.0
            )
            context.stroke(
                Path(ellipseIn: trackRect),
                with: .color(palette.border.opacity(isSelected ? 0.65 : 0.30)),
                lineWidth: lineWidth
            )

            guard ringIndex < visibleDays.count else { continue }
            let day = visibleDays[ringIndex]

            drawSleepArcs(
                in: context,
                center: canvasCenter,
                radius: radius,
                isSelected: isSelected,
                sleepArcs: day.sleepArcs
            )
            drawFeedDots(
                in: context,
                center: canvasCenter,
                radius: radius,
                isSelected: isSelected,
                feedPoints: day.feedPoints
            )
        }
    }

    private func drawSleepArcs(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        radius: CGFloat,
        isSelected: Bool,
        sleepArcs: [RhythmSleepArc]
    ) {
        let lineWidth: CGFloat = isSelected ? 7.0 : 4.5
        let ringOpacity = isSelected ? 1.0 : 0.45
        for arc in sleepArcs {
            let start = angle(forMinute: arc.startMinuteOfDay)
            let clampedEndMinute = max(arc.startMinuteOfDay + 1.0, arc.endMinuteOfDay)
            let end = angle(forMinute: min(1440.0, clampedEndMinute))
            var arcPath = Path()
            arcPath.addArc(
                center: canvasCenter,
                radius: radius,
                startAngle: start,
                endAngle: end,
                clockwise: false
            )
            let baseColor = arc.isNight ? palette.chartNightSleep : palette.chartDaySleep
            context.stroke(
                arcPath,
                with: .color(baseColor.opacity(ringOpacity)),
                style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt)
            )
        }
    }

    private func drawFeedDots(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        radius: CGFloat,
        isSelected: Bool,
        feedPoints: [RhythmFeedPoint]
    ) {
        for feed in feedPoints {
            let rad = angle(forMinute: feed.minuteOfDay).radians
            let feedX = canvasCenter.x + cos(rad) * radius
            let feedY = canvasCenter.y + cos(rad - (.pi / 2.0)) * radius
            let dotRadius: CGFloat = isSelected ? 3.5 : 2.5
            let dotRect = CGRect(
                x: feedX - dotRadius,
                y: feedY - dotRadius,
                width: dotRadius * 2.0,
                height: dotRadius * 2.0
            )
            let dotPath = Path(ellipseIn: dotRect)
            context.fill(
                dotPath,
                with: .color(palette.chartFeedMarker.opacity(isSelected ? 1.0 : 0.65))
            )
            context.stroke(
                dotPath,
                with: .color(palette.surface.opacity(isSelected ? 0.95 : 0.55)),
                lineWidth: 1.0
            )
        }
    }

    private func drawCurrentTimeNeedle(
        in context: GraphicsContext,
        center canvasCenter: CGPoint,
        bandInner: CGFloat,
        bandOuter: CGFloat
    ) {
        let nowRad = angle(forMinute: currentMinuteOfDay()).radians
        let nowCos = cos(nowRad)
        let nowVertical = cos(nowRad - (.pi / 2.0))
        var needle = Path()
        needle.move(
            to: CGPoint(
                x: canvasCenter.x + nowCos * bandInner,
                y: canvasCenter.y + nowVertical * bandInner
            )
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
        context.fill(
            Path(
                ellipseIn: CGRect(
                    x: tipCenter.x - tipRadius,
                    y: tipCenter.y - tipRadius,
                    width: tipRadius * 2.0,
                    height: tipRadius * 2.0
                )
            ),
            with: .color(palette.chartFeedMarker)
        )
    }

    private func angle(forMinute minute: Double) -> Angle {
        Angle.radians(-.pi / 2.0 + (minute / 1440.0) * 2.0 * .pi)
    }

    private func currentMinuteOfDay() -> Double {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.hour, .minute, .second], from: now)
        let mins = Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0)) + Double(comps.second ?? 0) / 60.0
        return min(1440.0, max(0.0, mins))
    }
}
