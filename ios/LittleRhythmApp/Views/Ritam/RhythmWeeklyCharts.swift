import Charts
import LittleRhythmCore
import SwiftUI

struct RhythmWeeklyChartsSection: View {
    let chronologicalDays: [RhythmDaySummary]
    let selectedDay: RhythmDaySummary?
    let volumeUnit: VolumeUnit
    let palette: NurseryPalette
    let locale: AppLocale
    let timeZone: TimeZone

    var body: some View {
        RhythmSleepChartCard(
            chronologicalDays: chronologicalDays,
            palette: palette,
            locale: locale,
            timeZone: timeZone
        )
        RhythmFeedChartCard(
            chronologicalDays: chronologicalDays,
            selectedDay: selectedDay,
            volumeUnit: volumeUnit,
            palette: palette,
            locale: locale,
            timeZone: timeZone
        )
        RhythmDiaperChartCard(
            chronologicalDays: chronologicalDays,
            palette: palette,
            locale: locale,
            timeZone: timeZone
        )
    }
}

private struct RhythmSleepChartCard: View {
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

    private var dayLabel: String { pick("Dan", "Day") }
    private var nightLabel: String { pick("Noć", "Night") }
    private var dayKeys: [String] { chronologicalDays.map(\.localDateKey) }

    private var upperBound: Double {
        let maxSleep = max(
            4.0,
            chronologicalDays.map { $0.daySleepHours + $0.nightSleepHours }.max() ?? 0.0
        )
        return ceil(maxSleep + 1.0)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("San po danima", "Sleep by day"))
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                RhythmLegendRow(
                    items: [
                        RhythmLegendItem(color: palette.chartDaySleep, title: dayLabel),
                        RhythmLegendItem(color: palette.chartNightSleep, title: nightLabel),
                    ],
                    palette: palette
                )

                sleepChart
            }
            .nurseryCard(palette: palette)
        }
    }

    private var sleepChart: some View {
        let resolved = MotionResolver.resolve(.draw, reduceMotion: reduceMotion, clock: clock)
        let revealScale: Double = (reduceMotion || resolved.animation == nil || hasDrawn) ? 1.0 : 0.0

        return Chart {
            sleepMarks(revealScale: revealScale)
        }
        .chartForegroundStyleScale([
            dayLabel: palette.chartDaySleep,
            nightLabel: palette.chartNightSleep,
        ])
        .chartLegend(.hidden)
        .chartYScale(domain: 0...upperBound)
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(palette.border)
                AxisValueLabel {
                    if let num = value.as(Double.self) {
                        Text("\(Int(num)) h")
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
        .frame(height: 170)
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
        .accessibilityLabel(pick("San po danima", "Sleep by day"))
        .accessibilityValue(sleepChartAccessibilitySummary())
    }

    @ChartContentBuilder
    private func sleepMarks(revealScale: Double) -> some ChartContent {
        ForEach(chronologicalDays) { day in
            let xLabel = RhythmDayFormatters.chartAxisLabel(for: day, timeZone: timeZone, locale: locale)
            if day.daySleepHours <= 0 && day.nightSleepHours <= 0 {
                BarMark(
                    x: .value(pick("Datum", "Date"), xLabel),
                    y: .value(pick("Sati", "Hours"), 0.0)
                )
                .foregroundStyle(Color.clear)
                .annotation(position: .top, alignment: .center) {
                    Text("—")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(palette.secondaryText)
                }
            } else {
                if day.daySleepHours > 0 {
                    BarMark(
                        x: .value(pick("Datum", "Date"), xLabel),
                        y: .value(pick("Sati", "Hours"), day.daySleepHours * revealScale)
                    )
                    .foregroundStyle(by: .value(pick("Deo dana", "Period"), dayLabel))
                }
                if day.nightSleepHours > 0 {
                    BarMark(
                        x: .value(pick("Datum", "Date"), xLabel),
                        y: .value(pick("Sati", "Hours"), day.nightSleepHours * revealScale)
                    )
                    .foregroundStyle(by: .value(pick("Deo dana", "Period"), nightLabel))
                }
            }
        }
    }

    private func sleepChartAccessibilitySummary() -> String {
        chronologicalDays.map { day in
            let title = RhythmDayFormatters.chipTitle(for: day, timeZone: timeZone, locale: locale)
            if day.sleepArcs.isEmpty {
                return "\(title): \(pick("nema zapisa", "no records"))"
            }
            return "\(title): \(RhythmDayFormatters.sleepSummaryText(for: day, locale: locale))"
        }.joined(separator: "; ")
    }
}
