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

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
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
                RhythmClockCanvas(
                    visibleDays: visibleDays,
                    clampedSelectedIndex: clampedSelectedIndex,
                    palette: palette,
                    now: now,
                    timeZone: timeZone,
                    labelMargin: labelMargin,
                    outerRadius: outerRadius,
                    innerHoleRadius: innerHoleRadius,
                    ringCount: ringCount,
                    ringStep: ringStep
                )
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

                RhythmClockCenterSummary(
                    selectedDay: selectedDay,
                    palette: palette,
                    locale: locale,
                    timeZone: timeZone,
                    holeDiameter: max(48.0, (innerHoleRadius - 6.0) * 2.0)
                )
            }
            .frame(width: side, height: side)
            .position(x: proxy.size.width / 2.0, y: proxy.size.height / 2.0)
        }
        .frame(maxWidth: 340)
        .aspectRatio(1, contentMode: .fit)
        .accessibilityRepresentation {
            accessibilityRingList
        }
    }

    private var accessibilityRingList: some View {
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

    private func dayHeadingLabel(for day: RhythmDaySummary) -> String {
        SerbianFormatter.formatDayHeading(for: day.dateKey, now: now, timeZone: timeZone, locale: locale)
    }

    private func accessibilitySummary(for day: RhythmDaySummary) -> String {
        guard day.hasAnyRecords else {
            return pick("Nema zabeleženih unosa.", "No recorded entries.")
        }

        var parts = [
            sleepAccessibilityPart(for: day),
            feedAccessibilityPart(for: day),
        ]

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

    private func sleepAccessibilityPart(for day: RhythmDaySummary) -> String {
        guard !day.sleepArcs.isEmpty else {
            return pick("Spavanje: nema zapisa.", "Sleep: no records.")
        }
        let totalDuration = SerbianFormatter.formatDuration(
            seconds: TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60),
            locale: locale
        )
        let spans = day.sleepArcs.map { arc in
            "\(formatMinuteClock(arc.startMinuteOfDay))–\(formatMinuteClock(arc.endMinuteOfDay))"
        }.joined(separator: ", ")
        return pick(
            "Spavanje ukupno \(totalDuration): \(spans).",
            "Sleep total \(totalDuration): \(spans)."
        )
    }

    private func feedAccessibilityPart(for day: RhythmDaySummary) -> String {
        guard day.feedCount > 0 else {
            return pick("Hranjenje: nema zapisa.", "Feeds: no records.")
        }
        let times = day.feedPoints
            .map { SerbianFormatter.formatClock24($0.occurredAtUtc, in: timeZone) }
            .joined(separator: ", ")
        return pick(
            "Hranjenje: \(day.feedCount) (\(times)).",
            "Feeds: \(day.feedCount) (\(times))."
        )
    }

    private func formatMinuteClock(_ minute: Double) -> String {
        let clamped = min(1440, max(0, Int(minute.rounded())))
        if clamped == 1440 {
            return "24:00"
        }
        let hours = clamped / 60
        let minutes = clamped % 60
        return String(format: "%02d:%02d", hours, minutes)
    }
}
