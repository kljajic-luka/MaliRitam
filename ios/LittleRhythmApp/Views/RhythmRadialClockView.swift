import LittleRhythmCore
import SwiftUI

/// Native SwiftUI `Canvas` 24-hour concentric radial clock displaying up to 7 local calendar days.
/// Ring 0 (outermost) is Today; ring 6 (innermost) is 6 days ago.
/// Strictly Layer-1 factual visualization: shows recorded observations only, with `"—"` on sparse days.
public struct RhythmRadialClockView: View {
    public let days: [RhythmDaySummary]
    @Binding public var selectedDayIndex: Int
    public let palette: NurseryPalette
    public let locale: AppLocale
    public let now: Date
    public let timeZone: TimeZone

    public init(
        days: [RhythmDaySummary],
        selectedDayIndex: Binding<Int>,
        palette: NurseryPalette,
        locale: AppLocale,
        now: Date,
        timeZone: TimeZone
    ) {
        self.days = days
        self._selectedDayIndex = selectedDayIndex
        self.palette = palette
        self.locale = locale
        self.now = now
        self.timeZone = timeZone
    }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    private var visibleDays: [RhythmDaySummary] {
        Array(days.prefix(7))
    }

    private var clampedSelectedIndex: Int {
        guard !visibleDays.isEmpty else { return 0 }
        return min(max(0, selectedDayIndex), visibleDays.count - 1)
    }

    private var selectedDay: RhythmDaySummary? {
        guard !visibleDays.isEmpty else { return nil }
        return visibleDays[clampedSelectedIndex]
    }

    public var body: some View {
        GeometryReader { proxy in
            let side = min(proxy.size.width, proxy.size.height)
            let center = CGPoint(x: side / 2.0, y: side / 2.0)
            let labelMargin = max(24.0, side * 0.088)
            let outerRadius = max(48.0, (side / 2.0) - labelMargin)
            let innerHoleRadius = max(28.0, outerRadius * 0.43)
            let ringCount = 7
            let ringStep = (outerRadius - innerHoleRadius) / CGFloat(ringCount - 1)

            ZStack {
                Canvas { context, canvasSize in
                    let canvasCenter = CGPoint(x: canvasSize.width / 2.0, y: canvasSize.height / 2.0)
                    let bandInner = max(10.0, innerHoleRadius - max(4.0, ringStep * 0.45))
                    let bandOuter = outerRadius + max(4.0, ringStep * 0.45)

                    // 1. Subtle shaded 20:00–06:30 night band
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

                    // 2. 3-hour radial hairlines and dial labels (00, 03, 06, 09, 12, 15, 18, 21)
                    let hourLabelRadius = bandOuter + (labelMargin * 0.48)
                    for hour in stride(from: 0, to: 24, by: 3) {
                        let rad = angle(forMinute: Double(hour) * 60.0).radians
                        let cosA = cos(rad)
                        let verticalFactor = cos(rad - (.pi / 2.0))

                        var tick = Path()
                        tick.move(to: CGPoint(x: canvasCenter.x + cosA * bandInner, y: canvasCenter.y + verticalFactor * bandInner))
                        tick.addLine(to: CGPoint(x: canvasCenter.x + cosA * bandOuter, y: canvasCenter.y + verticalFactor * bandOuter))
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

                    // 3. Concentric 7-day tracks, sleep arcs, and feed dots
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
                        let ringOpacity = isSelected ? 1.0 : 0.45

                        for arc in day.sleepArcs {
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

                        for feed in day.feedPoints {
                            let rad = angle(forMinute: feed.minuteOfDay).radians
                            let fx = canvasCenter.x + cos(rad) * radius
                            let fy = canvasCenter.y + cos(rad - (.pi / 2.0)) * radius
                            let dotRadius: CGFloat = isSelected ? 3.5 : 2.5
                            let dotRect = CGRect(
                                x: fx - dotRadius,
                                y: fy - dotRadius,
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

                    // 4. Current-time dashed needle
                    let nowRad = angle(forMinute: currentMinuteOfDay()).radians
                    let nowCos = cos(nowRad)
                    let nowVertical = cos(nowRad - (.pi / 2.0))
                    var needle = Path()
                    needle.move(to: CGPoint(x: canvasCenter.x + nowCos * bandInner, y: canvasCenter.y + nowVertical * bandInner))
                    needle.addLine(to: CGPoint(x: canvasCenter.x + nowCos * (bandOuter + 2.0), y: canvasCenter.y + nowVertical * (bandOuter + 2.0)))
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
                        Path(ellipseIn: CGRect(
                            x: tipCenter.x - tipRadius,
                            y: tipCenter.y - tipRadius,
                            width: tipRadius * 2.0,
                            height: tipRadius * 2.0
                        )),
                        with: .color(palette.chartFeedMarker)
                    )
                }
                .contentShape(Circle())
                .gesture(
                    SpatialTapGesture()
                        .onEnded { value in
                            selectNearestRing(
                                tapLocation: value.location,
                                center: center,
                                outerRadius: outerRadius,
                                innerHoleRadius: innerHoleRadius,
                                ringStep: ringStep
                            )
                        }
                )

                centerSummaryView(holeDiameter: max(48.0, (innerHoleRadius - 6.0) * 2.0))
            }
            .frame(width: side, height: side)
            .position(x: proxy.size.width / 2.0, y: proxy.size.height / 2.0)
        }
        .frame(maxWidth: 340)
        .aspectRatio(1, contentMode: .fit)
        .accessibilityRepresentation {
            VStack {
                ForEach(Array(visibleDays.enumerated()), id: \.element.id) { index, day in
                    Button {
                        selectedDayIndex = index
                    } label: {
                        Text(dayHeadingLabel(for: day))
                    }
                    .accessibilityLabel(dayHeadingLabel(for: day))
                    .accessibilityValue(accessibilitySummary(for: day))
                    .accessibilityAddTraits(index == clampedSelectedIndex ? .isSelected : [])
                }
            }
        }
    }

    private func centerSummaryView(holeDiameter: CGFloat) -> some View {
        VStack(spacing: 2) {
            if let day = selectedDay {
                Text(shortDayLabel(for: day))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                if day.sleepArcs.isEmpty {
                    Text("—")
                        .font(.title3.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                    Text(pick("Nema sna", "No sleep"))
                        .font(.caption2)
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                } else {
                    Text(formattedSleepHours(day.totalSleepHours))
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text(pick("sna", "sleep"))
                        .font(.caption2)
                        .foregroundStyle(palette.secondaryText)
                        .lineLimit(1)
                }
            } else {
                Text("—")
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .padding(.horizontal, NotebookSpacing.xxs)
        .frame(width: holeDiameter, height: holeDiameter)
        .allowsHitTesting(false)
    }

    private func selectNearestRing(
        tapLocation: CGPoint,
        center: CGPoint,
        outerRadius: CGFloat,
        innerHoleRadius: CGFloat,
        ringStep: CGFloat
    ) {
        guard !visibleDays.isEmpty else { return }
        let dist = hypot(tapLocation.x - center.x, tapLocation.y - center.y)
        let tolerance = max(14.0, ringStep * 0.6)
        guard dist >= innerHoleRadius - tolerance && dist <= outerRadius + tolerance else {
            return
        }

        var bestIndex = clampedSelectedIndex
        var bestDelta = CGFloat.greatestFiniteMagnitude
        for index in 0..<visibleDays.count {
            let radius = outerRadius - CGFloat(index) * ringStep
            let delta = abs(dist - radius)
            if delta < bestDelta {
                bestDelta = delta
                bestIndex = index
            }
        }
        selectedDayIndex = bestIndex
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

    private func formattedSleepHours(_ hours: Double) -> String {
        let formatted = String(format: "%.1f", hours)
        let localized = locale == .srLatn ? formatted.replacingOccurrences(of: ".", with: ",") : formatted
        return "\(localized) h"
    }

    private func shortDayLabel(for day: RhythmDaySummary) -> String {
        if day.dayIndex == 0 {
            return pick("Danas", "Today")
        }
        if day.dayIndex == 1 {
            return pick("Juče", "Yesterday")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.month, .day], from: day.date)
        let d = comps.day ?? 1
        let m = comps.month ?? 1
        return locale == .srLatn ? "\(d).\(m)." : "\(m)/\(d)"
    }

    private func dayHeadingLabel(for day: RhythmDaySummary) -> String {
        SerbianFormatter.formatDayHeading(for: day.dateKey, now: now, timeZone: timeZone, locale: locale)
    }

    private func accessibilitySummary(for day: RhythmDaySummary) -> String {
        guard day.hasAnyRecords else {
            return pick("Nema zabeleženih unosa.", "No recorded entries.")
        }

        var parts: [String] = []
        if day.sleepArcs.isEmpty {
            parts.append(pick("Spavanje: nema zapisa.", "Sleep: no records."))
        } else {
            let totalDuration = SerbianFormatter.formatDuration(
                seconds: TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60),
                locale: locale
            )
            let spans = day.sleepArcs.map { arc in
                "\(formatMinuteClock(arc.startMinuteOfDay))–\(formatMinuteClock(arc.endMinuteOfDay))"
            }.joined(separator: ", ")
            parts.append(
                pick(
                    "Spavanje ukupno \(totalDuration): \(spans).",
                    "Sleep total \(totalDuration): \(spans)."
                )
            )
        }

        if day.feedCount == 0 {
            parts.append(pick("Hranjenje: nema zapisa.", "Feeds: no records."))
        } else {
            let times = day.feedPoints
                .map { SerbianFormatter.formatClock24($0.occurredAtUtc, in: timeZone) }
                .joined(separator: ", ")
            parts.append(
                pick(
                    "Hranjenje: \(day.feedCount) (\(times)).",
                    "Feeds: \(day.feedCount) (\(times))."
                )
            )
        }

        if day.totalDiapers > 0 {
            parts.append(
                pick(
                    "Pelene: \(day.totalDiapers).",
                    "Diapers: \(day.totalDiapers)."
                )
            )
        }

        return parts.joined(separator: " ")
    }

    private func formatMinuteClock(_ minute: Double) -> String {
        let clamped = min(1440, max(0, Int(minute.rounded())))
        if clamped == 1440 {
            return "24:00"
        }
        let h = clamped / 60
        let m = clamped % 60
        return String(format: "%02d:%02d", h, m)
    }
}
