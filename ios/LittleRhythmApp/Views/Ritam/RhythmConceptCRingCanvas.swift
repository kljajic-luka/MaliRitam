import LittleRhythmCore
import SwiftUI

/// Immutable quantized render state for `RhythmConceptCRingCanvas` so SwiftUI's `.equatable()`
/// skips redraws whenever unrelated 1 Hz center timer ticks fire (Spec §6.2).
struct RhythmConceptCRingRenderModel: Equatable {
    let metrics: RhythmConceptCRingMetrics
    let sleepBlocks: [RhythmConceptCSleepBlock]
    let feedMarkers: [RhythmConceptCFeedMarker]
    let diaperMarkers: [RhythmConceptCDiaperMarker]
    let nowMinuteQuantized: Int?
    let futureStartMinute: Int?
    let futureEndMinute: Int?
    let highlightedEventId: String?
    let scrubMinuteQuantized: Int?
    let theme: ResolvedTheme
    let increasedContrast: Bool
}

/// Cached `Equatable` SwiftUI `Canvas` rendering the Concept C 24-hour ring:
/// - 18 pt track (20% base, darker 20:00–06:30 night band, fainter future segment)
/// - Shape + colour encoding: sleep = round-cap arc, feed = outer-orbit dot, diaper = inner-edge tick
/// - Hollow "Now" dot directly on the ring (never a dashed spoke from the center)
/// - Cardinal `00 / 06 / 12 / 18` labels in 12 pt muted monospaced rounded type
/// - Zero solar rim on the in-app ring (`FD #15`; solar rim stays on Sticker/Postcard exports)
struct RhythmConceptCRingCanvas: View, Equatable {
    let model: RhythmConceptCRingRenderModel

    var body: some View {
        let palette = NurseryPalette.palette(for: model.theme)
        let metrics = model.metrics
        let center = CGPoint(x: metrics.centerX, y: metrics.centerY)
        let radius = CGFloat(metrics.ringRadius)
        let stroke = CGFloat(metrics.strokeWidth)

        Canvas { context, _ in
            drawTracks(in: context, center: center, radius: radius, stroke: stroke, palette: palette)
            drawSleepBlocks(in: context, center: center, radius: radius, stroke: stroke, palette: palette)
            drawDiaperTicks(in: context, center: center, palette: palette)
            drawFeedDots(in: context, center: center, palette: palette)
            if let nowMin = model.nowMinuteQuantized {
                drawNowDot(in: context, center: center, radius: radius, minute: Double(nowMin), palette: palette)
            }
            if let scrubMin = model.scrubMinuteQuantized {
                drawScrubThumb(in: context, center: center, radius: radius, minute: Double(scrubMin), palette: palette)
            }
            drawCardinalLabels(in: context, center: center, palette: palette)
        }
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
    }

    private func drawTracks(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, stroke: CGFloat, palette: NurseryPalette
    ) {
        let isNight = model.theme == .night
        let baseTrackColor =
            isNight
            ? palette.primaryText.opacity(model.increasedContrast ? 0.24 : 0.14)
            : palette.primaryText.opacity(model.increasedContrast ? 0.22 : 0.12)
        let nightBandColor =
            isNight
            ? palette.sleepAccent.opacity(model.increasedContrast ? 0.30 : RhythmConceptCRingMetrics.trackOpacity)
            : palette.sleepAccent.opacity(model.increasedContrast ? 0.28 : RhythmConceptCRingMetrics.trackOpacity)

        let fullRect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2.0, height: radius * 2.0)
        context.stroke(Path(ellipseIn: fullRect), with: .color(baseTrackColor), lineWidth: stroke)

        // Subtle darker track segment across 20:00–06:30 night hours.
        var nightPath = Path()
        nightPath.addArc(
            center: center, radius: radius,
            startAngle: angle(forMinute: RhythmConceptCBuilder.nightBandStartMinute),
            endAngle: angle(forMinute: RhythmConceptCBuilder.nightBandEndMinute),
            clockwise: false
        )
        context.stroke(nightPath, with: .color(nightBandColor), style: StrokeStyle(lineWidth: stroke, lineCap: .butt))

        // Fainter future track so upcoming hours read as "not yet", not "missing".
        if let fStart = model.futureStartMinute, let fEnd = model.futureEndMinute, fStart != fEnd {
            let fadeColor = palette.background.opacity(isNight ? 0.58 : 0.52)
            var futurePath = Path()
            futurePath.addArc(
                center: center, radius: radius,
                startAngle: angle(forMinute: Double(fStart)),
                endAngle: angle(forMinute: Double(fEnd)),
                clockwise: false
            )
            context.stroke(futurePath, with: .color(fadeColor), style: StrokeStyle(lineWidth: stroke, lineCap: .butt))
        }
    }

    private func drawSleepBlocks(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, stroke: CGFloat, palette: NurseryPalette
    ) {
        let sleepColor = model.increasedContrast ? palette.sleepAccent : palette.chartDaySleep
        let hasSelection = model.highlightedEventId != nil

        for block in model.sleepBlocks {
            let isSelected = model.highlightedEventId == "sleep:\(block.id)"
            let opacity: Double = hasSelection ? (isSelected ? 1.0 : 0.34) : 1.0
            let startAngle = angle(forMinute: block.startMinute)
            let endMinute =
                block.wrapsMidnight
                ? block.endMinute
                : min(1440.0, max(block.startMinute + 2.0, block.endMinute))
            let endAngle = angle(forMinute: endMinute)

            var arcPath = Path()
            arcPath.addArc(
                center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false
            )
            context.stroke(
                arcPath,
                with: .color(sleepColor.opacity(opacity)),
                style: StrokeStyle(lineWidth: stroke, lineCap: .round)
            )
        }
    }

    private func drawDiaperTicks(in context: GraphicsContext, center: CGPoint, palette: NurseryPalette) {
        let baseColor = model.increasedContrast ? palette.diaperAccent : palette.chartDiaperWet
        let innerR = model.metrics.diaperInnerRadius
        let outerR = model.metrics.diaperOuterRadius
        let hasSelection = model.highlightedEventId != nil

        for diaper in model.diaperMarkers {
            let isSelected = model.highlightedEventId == "diaper:\(diaper.id)"
            let opacity: Double = hasSelection ? (isSelected ? 1.0 : 0.35) : 0.92
            let start = circlePoint(center: center, radius: innerR, minute: diaper.minuteOfDay)
            let end = circlePoint(center: center, radius: outerR, minute: diaper.minuteOfDay)
            var tick = Path()
            tick.move(to: start)
            tick.addLine(to: end)
            context.stroke(
                tick,
                with: .color(baseColor.opacity(opacity)),
                style: StrokeStyle(lineWidth: isSelected ? 3.0 : 2.0, lineCap: .round)
            )
        }
    }

    private func drawFeedDots(in context: GraphicsContext, center: CGPoint, palette: NurseryPalette) {
        let baseColor = model.increasedContrast ? palette.feedAccent : palette.chartFeedMarker
        let orbitR = model.metrics.feedOrbitRadius
        let hasSelection = model.highlightedEventId != nil

        for feed in model.feedMarkers {
            let isSelected = model.highlightedEventId == "feed:\(feed.id)"
            let opacity: Double = hasSelection ? (isSelected ? 1.0 : 0.38) : 1.0
            let dotR: CGFloat = isSelected ? 5.2 : 3.8
            let pos = circlePoint(center: center, radius: orbitR, minute: feed.minuteOfDay)
            let rect = CGRect(x: pos.x - dotR, y: pos.y - dotR, width: dotR * 2.0, height: dotR * 2.0)
            let dotPath = Path(ellipseIn: rect)
            context.fill(dotPath, with: .color(baseColor.opacity(opacity)))
            context.stroke(dotPath, with: .color(palette.background.opacity(0.95)), lineWidth: 1.5)
        }
    }

    private func drawNowDot(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, minute: Double, palette: NurseryPalette
    ) {
        let pos = circlePoint(center: center, radius: Double(radius), minute: minute)
        let dotR: CGFloat = 5.5
        let rect = CGRect(x: pos.x - dotR, y: pos.y - dotR, width: dotR * 2.0, height: dotR * 2.0)
        let path = Path(ellipseIn: rect)
        context.fill(path, with: .color(palette.background))
        context.stroke(path, with: .color(palette.primaryText), lineWidth: 2.5)
    }

    private func drawScrubThumb(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, minute: Double, palette: NurseryPalette
    ) {
        let pos = circlePoint(center: center, radius: Double(radius), minute: minute)
        let dotR: CGFloat = 7.5
        let rect = CGRect(x: pos.x - dotR, y: pos.y - dotR, width: dotR * 2.0, height: dotR * 2.0)
        let path = Path(ellipseIn: rect)
        context.fill(path, with: .color(palette.surface))
        context.stroke(path, with: .color(palette.accent), lineWidth: 2.5)
    }

    private func drawCardinalLabels(in context: GraphicsContext, center: CGPoint, palette: NurseryPalette) {
        let labelR = model.metrics.cardinalLabelRadius
        for hour in [0, 6, 12, 18] {
            let pos = circlePoint(center: center, radius: labelR, minute: Double(hour) * 60.0)
            let label = Text(String(format: "%02d", hour))
                .font(.system(size: 12, weight: .medium, design: .rounded).monospacedDigit())
                .foregroundStyle(palette.secondaryText)
            context.draw(label, at: pos, anchor: .center)
        }
    }

    private func circlePoint(center: CGPoint, radius: Double, minute: Double) -> CGPoint {
        let raw = RhythmConceptCGeometry.pointOnCircle(
            centerX: Double(center.x), centerY: Double(center.y), radius: radius, minute: minute
        )
        return CGPoint(x: raw.x, y: raw.y)
    }

    private func angle(forMinute minute: Double) -> Angle {
        Angle.radians(RhythmConceptCGeometry.radians(forMinute: minute))
    }
}
