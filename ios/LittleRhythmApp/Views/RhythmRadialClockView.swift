import LittleRhythmCore
import SwiftUI

/// Native SwiftUI `Canvas` + `trim` 24-hour concentric radial clock displaying up to 7 local calendar days.
/// Ring 0 (outermost) is Today; ring 6 (innermost) is 6 days ago.
/// Strictly Layer-1 factual visualization: shows recorded observations only, with `"—"` on sparse days.
public struct RhythmRadialClockView: View {
    public let days: [RhythmDaySummary]
    @Binding public var selectedDayIndex: Int
    public let palette: NurseryPalette
    public let locale: AppLocale
    public let l10n: L10n
    public let now: Date
    public let timeZone: TimeZone
    public let onTapCenterSummary: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast

    public init(
        days: [RhythmDaySummary],
        selectedDayIndex: Binding<Int>,
        palette: NurseryPalette,
        locale: AppLocale,
        l10n: L10n,
        now: Date,
        timeZone: TimeZone,
        onTapCenterSummary: @escaping () -> Void = {}
    ) {
        self.days = days
        self._selectedDayIndex = selectedDayIndex
        self.palette = palette
        self.locale = locale
        self.l10n = l10n
        self.now = now
        self.timeZone = timeZone
        self.onTapCenterSummary = onTapCenterSummary
    }

    private func pick(_ serbian: String, _ english: String) -> String { locale == .srLatn ? serbian : english }
    private var visibleDays: [RhythmDaySummary] { Array(days.prefix(7)) }
    private var clampedSelectedIndex: Int {
        visibleDays.isEmpty ? 0 : min(max(0, selectedDayIndex), visibleDays.count - 1)
    }
    private var selectedDay: RhythmDaySummary? { visibleDays.isEmpty ? nil : visibleDays[clampedSelectedIndex] }

    public var body: some View {
        let heroMaxWidth: CGFloat = dynamicTypeSize.isAccessibilitySize ? 300 : 340
        let solarAnchorDay = selectedDay ?? visibleDays.first
        let solarDate = solarAnchorDay?.date ?? now
        let solarDateKey = solarAnchorDay?.dateKey ?? "today"
        let solarWindow = SolarEphemerisCache.shared.window(for: solarDate, dateKey: solarDateKey, timeZone: timeZone)

        GeometryReader { proxy in
            let layout = RhythmClockRingLayout(containerWidth: proxy.size.width, containerHeight: proxy.size.height)
            let side = CGFloat(layout.side)
            let center = CGPoint(x: layout.centerX, y: layout.centerY)
            let labelMargin = CGFloat(layout.labelMargin)
            let outerRadius = CGFloat(layout.outerRadius)
            let innerHoleRadius = CGFloat(layout.innerHoleRadius)
            let ringCount = layout.ringCount
            let ringStep = CGFloat(layout.ringStep)
            let selectedRadius = CGFloat(layout.radius(forRingIndex: clampedSelectedIndex))

            ZStack {
                ZStack {
                    RhythmClockCanvas(
                        visibleDays: visibleDays, clampedSelectedIndex: clampedSelectedIndex, palette: palette,
                        center: center, labelMargin: labelMargin, outerRadius: outerRadius,
                        innerHoleRadius: innerHoleRadius, ringCount: ringCount, ringStep: ringStep,
                        solarWindow: solarWindow,
                        increasedContrast: colorSchemeContrast == .increased
                    )
                    .frame(width: side, height: side)
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)

                    if let day = selectedDay {
                        ZStack {
                            ForEach(Array(day.sleepArcs.enumerated()), id: \.offset) { index, arc in
                                RhythmAnimatedSleepArc(
                                    arc: arc, arcIndex: index, center: center, radius: selectedRadius,
                                    color: arc.isNight ? palette.chartNightSleep : palette.chartDaySleep,
                                    lineWidth: 7.0
                                )
                            }
                        }
                        .frame(width: side, height: side)
                        .id(day.id)
                        .allowsHitTesting(false)
                    }

                    RhythmClockOverlayCanvas(
                        selectedFeedPoints: selectedDay?.feedPoints ?? [], center: center,
                        selectedRadius: selectedRadius, palette: palette, now: now, timeZone: timeZone,
                        outerRadius: outerRadius, innerHoleRadius: innerHoleRadius, ringStep: ringStep
                    )
                    .frame(width: side, height: side)
                    .allowsHitTesting(false)
                }
                .frame(width: side, height: side)
                .contentShape(Circle())
                .gesture(
                    SpatialTapGesture().onEnded { value in
                        selectNearestRing(
                            tapLocation: value.location, center: center,
                            outerRadius: outerRadius, innerHoleRadius: innerHoleRadius, ringStep: ringStep
                        )
                    }
                )
                .accessibilityRepresentation { accessibilityRingList }

                RhythmClockCenterSummary(
                    selectedDay: selectedDay, palette: palette, locale: locale, l10n: l10n,
                    timeZone: timeZone, holeDiameter: max(76.0, (innerHoleRadius - 6.0) * 2.0),
                    onTap: onTapCenterSummary
                )
            }
            .frame(width: side, height: side)
            .position(x: proxy.size.width / 2.0, y: proxy.size.height / 2.0)
        }
        .frame(maxWidth: heroMaxWidth)
        .aspectRatio(1, contentMode: .fit)
    }

    private var accessibilityRingList: some View {
        VStack {
            ForEach(Array(visibleDays.enumerated()), id: \.element.id) { index, day in
                Button {
                    selectDay(index)
                } label: {
                    Text(dayHeadingLabel(for: day))
                }
                .accessibilityLabel(dayHeadingLabel(for: day))
                .accessibilityValue(accessibilitySummary(for: day))
                .accessibilityAddTraits(index == clampedSelectedIndex ? .isSelected : [])
            }
        }
    }

    private func selectDay(_ index: Int) {
        let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
        withAnimation(resolved.animation) { selectedDayIndex = index }
    }

    private func selectNearestRing(
        tapLocation: CGPoint, center: CGPoint, outerRadius: CGFloat, innerHoleRadius: CGFloat, ringStep: CGFloat
    ) {
        guard !visibleDays.isEmpty else { return }
        let dist = hypot(tapLocation.x - center.x, tapLocation.y - center.y)
        let tolerance = max(14.0, ringStep * 0.6)
        guard dist >= innerHoleRadius - tolerance && dist <= outerRadius + tolerance else { return }

        var bestIndex = clampedSelectedIndex
        var bestDelta = CGFloat.greatestFiniteMagnitude
        for index in 0..<visibleDays.count {
            let delta = abs(dist - (outerRadius - CGFloat(index) * ringStep))
            if delta < bestDelta {
                bestDelta = delta
                bestIndex = index
            }
        }
        selectDay(bestIndex)
    }

    private func dayHeadingLabel(for day: RhythmDaySummary) -> String {
        SerbianFormatter.formatDayHeading(for: day.dateKey, now: now, timeZone: timeZone, locale: locale)
    }

    private func accessibilitySummary(for day: RhythmDaySummary) -> String {
        guard day.hasAnyRecords else { return pick("Nema zabeleženih unosa.", "No recorded entries.") }
        var parts = [sleepAccessibilityPart(for: day), feedAccessibilityPart(for: day)]
        if day.totalDiapers > 0 {
            parts.append(pick("Pelene: \(day.totalDiapers).", "Diapers: \(day.totalDiapers)."))
        }
        return parts.joined(separator: " ")
    }

    private func sleepAccessibilityPart(for day: RhythmDaySummary) -> String {
        guard !day.sleepArcs.isEmpty else { return pick("Spavanje: nema zapisa.", "Sleep: no records.") }
        let totalDuration = SerbianFormatter.formatDuration(
            seconds: TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60), locale: locale
        )
        let spans = day.sleepArcs.map { arc in
            let start = RhythmDayFormatters.formatMinuteClock(arc.startMinuteOfDay)
            let end = RhythmDayFormatters.formatMinuteClock(arc.endMinuteOfDay)
            return "\(start)–\(end)"
        }.joined(separator: ", ")
        return pick("Spavanje ukupno \(totalDuration): \(spans).", "Sleep total \(totalDuration): \(spans).")
    }

    private func feedAccessibilityPart(for day: RhythmDaySummary) -> String {
        guard day.feedCount > 0 else { return pick("Hranjenje: nema zapisa.", "Feeds: no records.") }
        let times = day.feedPoints
            .map { SerbianFormatter.formatClock24($0.occurredAtUtc, in: timeZone) }
            .joined(separator: ", ")
        return pick("Hranjenje: \(day.feedCount) (\(times)).", "Feeds: \(day.feedCount) (\(times)).")
    }
}
