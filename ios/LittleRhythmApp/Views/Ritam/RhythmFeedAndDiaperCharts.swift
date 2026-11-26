import Charts
import LittleRhythmCore
import SwiftUI

struct RhythmFeedChartCard: View {
    let chronologicalDays: [RhythmDaySummary]
    let selectedDay: RhythmDaySummary?
    let volumeUnit: VolumeUnit
    let palette: NurseryPalette
    let locale: AppLocale
    let timeZone: TimeZone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @State private var hasDrawn = false

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var upperBound: Int {
        max(4, chronologicalDays.map(\.feedCount).max() ?? 0) + 1
    }

    private var dayKeys: [String] { chronologicalDays.map(\.localDateKey) }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Hranjenja po danima", "Feeds by day"))
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                RhythmLegendRow(
                    items: [RhythmLegendItem(color: palette.chartFeedMarker, title: pick("Hranjenje", "Feed"))],
                    palette: palette
                )

                if let selectedDay, selectedDay.bottleVolumeMl > 0 {
                    let volumeFormatted = SerbianFormatter.formatVolume(
                        ml: selectedDay.bottleVolumeMl,
                        unit: volumeUnit,
                        locale: locale
                    )
                    Text(
                        pick(
                            "Zabeležena količina na flašicu za izabrani dan: \(volumeFormatted)",
                            "Recorded bottle volume for selected day: \(volumeFormatted)"
                        )
                    )
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                }

                feedChart
            }
            .nurseryCard(palette: palette)
        }
    }

    private var feedChart: some View {
        let resolved = MotionResolver.resolve(.draw, reduceMotion: reduceMotion, clock: clock)
        let revealScale: Double = (reduceMotion || resolved.animation == nil || hasDrawn) ? 1.0 : 0.0

        return Chart {
            feedMarks(revealScale: revealScale)
        }
        .chartLegend(.hidden)
        .chartYScale(domain: 0...Double(upperBound))
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(palette.border)
                AxisValueLabel {
                    if let num = value.as(Int.self) {
                        Text("\(num)")
                            .font(.number(.caption, weight: .regular))
                            .foregroundStyle(palette.secondaryText)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let text = value.as(String.self) {
                        Text(text)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.secondaryText)
                    }
                }
            }
        }
        .frame(height: 155)
        .animation(resolved.animation, value: revealScale)
        .task {
            if !hasDrawn { hasDrawn = true }
        }
        .onChange(of: dayKeys) { _, _ in
            guard !reduceMotion, resolved.animation != nil else {
                hasDrawn = true
                return
            }
            hasDrawn = false
            Task { @MainActor in hasDrawn = true }
        }
        .onChange(of: reduceMotion) { _, isReduced in
            if isReduced { hasDrawn = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pick("Hranjenja po danima", "Feeds by day"))
        .accessibilityValue(feedChartAccessibilitySummary())
    }

    @ChartContentBuilder
    private func feedMarks(revealScale: Double) -> some ChartContent {
        ForEach(chronologicalDays) { day in
            let xLabel = RhythmDayFormatters.chartAxisLabel(for: day, timeZone: timeZone, locale: locale)
            if day.feedCount == 0 {
                BarMark(
                    x: .value(pick("Datum", "Date"), xLabel),
                    y: .value(pick("Broj", "Count"), 0.0)
                )
                .foregroundStyle(Color.clear)
                .annotation(position: .top, alignment: .center) {
                    Text("—")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.secondaryText)
                }
            } else {
                BarMark(
                    x: .value(pick("Datum", "Date"), xLabel),
                    y: .value(pick("Broj", "Count"), Double(day.feedCount) * revealScale)
                )
                .foregroundStyle(palette.chartFeedMarker)
            }
        }
    }

    private func feedChartAccessibilitySummary() -> String {
        chronologicalDays.map { day in
            let title = RhythmDayFormatters.chipTitle(for: day, timeZone: timeZone, locale: locale)
            return "\(title): \(RhythmDayFormatters.feedSummaryText(for: day, locale: locale))"
        }.joined(separator: "; ")
    }
}

struct RhythmDiaperChartCard: View {
    let chronologicalDays: [RhythmDaySummary]
    let palette: NurseryPalette
    let locale: AppLocale
    let timeZone: TimeZone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @State private var hasDrawn = false

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var wetLabel: String { pick("Mokre", "Wet") }
    private var dirtyLabel: String { pick("Prljave", "Dirty") }
    private var noDetailsLabel: String { pick("Bez detalja", "No details") }
    private var dayKeys: [String] { chronologicalDays.map(\.localDateKey) }

    private var legendItems: [RhythmLegendItem] {
        let hasUnspecifiedOnlyDay = chronologicalDays.contains {
            $0.totalDiapers > 0 && $0.wetDiapers == 0 && $0.dirtyDiapers == 0
        }
        var items = [
            RhythmLegendItem(color: palette.chartDiaperWet, title: wetLabel),
            RhythmLegendItem(color: palette.chartDiaperDirty, title: dirtyLabel),
        ]
        if hasUnspecifiedOnlyDay {
            items.append(RhythmLegendItem(color: palette.secondaryText, title: noDetailsLabel))
        }
        return items
    }

    private var upperBound: Int {
        let maxDiapers = max(
            4,
            chronologicalDays.map { max($0.totalDiapers, $0.wetDiapers + $0.dirtyDiapers) }.max() ?? 0
        )
        return maxDiapers + 1
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Pelene po danima", "Diapers by day"))
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                RhythmLegendRow(items: legendItems, palette: palette)
                diaperChart
            }
            .nurseryCard(palette: palette)
        }
    }

    private var diaperChart: some View {
        let resolved = MotionResolver.resolve(.draw, reduceMotion: reduceMotion, clock: clock)
        let revealScale: Double = (reduceMotion || resolved.animation == nil || hasDrawn) ? 1.0 : 0.0

        return Chart {
            diaperMarks(revealScale: revealScale)
        }
        .chartForegroundStyleScale([
            wetLabel: palette.chartDiaperWet,
            dirtyLabel: palette.chartDiaperDirty,
            noDetailsLabel: palette.secondaryText,
        ])
        .chartLegend(.hidden)
        .chartYScale(domain: 0...Double(upperBound))
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(palette.border)
                AxisValueLabel {
                    if let num = value.as(Int.self) {
                        Text("\(num)")
                            .font(.number(.caption, weight: .regular))
                            .foregroundStyle(palette.secondaryText)
                    }
                }
            }
        }
        .chartXAxis {
            AxisMarks { value in
                AxisValueLabel {
                    if let text = value.as(String.self) {
                        Text(text)
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(palette.secondaryText)
                    }
                }
            }
        }
        .frame(height: 155)
        .animation(resolved.animation, value: revealScale)
        .task {
            if !hasDrawn { hasDrawn = true }
        }
        .onChange(of: dayKeys) { _, _ in
            guard !reduceMotion, resolved.animation != nil else {
                hasDrawn = true
                return
            }
            hasDrawn = false
            Task { @MainActor in hasDrawn = true }
        }
        .onChange(of: reduceMotion) { _, isReduced in
            if isReduced { hasDrawn = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(pick("Pelene po danima", "Diapers by day"))
        .accessibilityValue(diaperChartAccessibilitySummary())
    }

    @ChartContentBuilder
    private func diaperMarks(revealScale: Double) -> some ChartContent {
        ForEach(chronologicalDays) { day in
            let xLabel = RhythmDayFormatters.chartAxisLabel(for: day, timeZone: timeZone, locale: locale)
            if day.totalDiapers == 0 {
                BarMark(
                    x: .value(pick("Datum", "Date"), xLabel),
                    y: .value(pick("Broj", "Count"), 0.0)
                )
                .foregroundStyle(Color.clear)
                .annotation(position: .top, alignment: .center) {
                    Text("—")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.secondaryText)
                }
            } else if day.wetDiapers == 0 && day.dirtyDiapers == 0 {
                BarMark(
                    x: .value(pick("Datum", "Date"), xLabel),
                    y: .value(pick("Broj", "Count"), Double(day.totalDiapers) * revealScale)
                )
                .foregroundStyle(by: .value(pick("Stanje", "State"), noDetailsLabel))
            } else {
                if day.wetDiapers > 0 {
                    BarMark(
                        x: .value(pick("Datum", "Date"), xLabel),
                        y: .value(pick("Broj", "Count"), Double(day.wetDiapers) * revealScale)
                    )
                    .foregroundStyle(by: .value(pick("Stanje", "State"), wetLabel))
                }
                if day.dirtyDiapers > 0 {
                    BarMark(
                        x: .value(pick("Datum", "Date"), xLabel),
                        y: .value(pick("Broj", "Count"), Double(day.dirtyDiapers) * revealScale)
                    )
                    .foregroundStyle(by: .value(pick("Stanje", "State"), dirtyLabel))
                }
            }
        }
    }

    private func diaperChartAccessibilitySummary() -> String {
        chronologicalDays.map { day in
            let title = RhythmDayFormatters.chipTitle(for: day, timeZone: timeZone, locale: locale)
            return "\(title): \(RhythmDayFormatters.diaperSummaryText(for: day, locale: locale))"
        }.joined(separator: "; ")
    }
}
