import LittleRhythmCore
import SwiftUI

struct RhythmSelectedDayBreakdown: View {
    let selectedDay: RhythmDaySummary?
    let volumeUnit: VolumeUnit
    let tummyTimeTitle: String
    let palette: NurseryPalette
    let locale: AppLocale
    let now: Date
    let timeZone: TimeZone

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var heading: String {
        if let day = selectedDay {
            let dayTitle = SerbianFormatter.formatDayHeading(
                for: day.dateKey,
                now: now,
                timeZone: timeZone,
                locale: locale
            )
            return pick("Zabeleženo za: \(dayTitle)", "Recorded for: \(dayTitle)")
        }
        return pick("Zabeleženo za izabrani dan", "Recorded for selected day")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(heading)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            if let day = selectedDay {
                breakdownCard(for: day)
            } else {
                Text(pick("Nema zapisa", "No records"))
                    .font(.body)
                    .foregroundStyle(palette.secondaryText)
                    .padding(NotebookSpacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .notebookLedgerSurface(palette: palette)
            }
        }
    }

    private func breakdownCard(for day: RhythmDaySummary) -> some View {
        VStack(spacing: 0) {
            RhythmBreakdownRow(
                icon: "moon.zzz",
                title: pick("San", "Sleep"),
                value: RhythmDayFormatters.sleepSummaryText(for: day, locale: locale),
                detail: RhythmDayFormatters.sleepBreakdownDetail(for: day, locale: locale),
                palette: palette
            )

            NotebookHairlineDivider(palette: palette)

            RhythmBreakdownRow(
                icon: "drop",
                title: pick("Hranjenje", "Feeds"),
                value: RhythmDayFormatters.feedSummaryText(for: day, locale: locale),
                detail: RhythmDayFormatters.feedVolumeDetail(for: day, volumeUnit: volumeUnit, locale: locale),
                palette: palette
            )

            NotebookHairlineDivider(palette: palette)

            RhythmBreakdownRow(
                icon: "leaf",
                title: pick("Pelene", "Diapers"),
                value: RhythmDayFormatters.diaperSummaryText(for: day, locale: locale),
                detail: RhythmDayFormatters.diaperBreakdownDetail(for: day, locale: locale),
                palette: palette
            )

            if day.tummyTimeCount > 0 {
                NotebookHairlineDivider(palette: palette)

                RhythmBreakdownRow(
                    icon: "figure.play",
                    title: tummyTimeTitle,
                    value: "\(day.tummyTimeMinutes) min",
                    detail: nil,
                    palette: palette
                )
            }
        }
        .notebookLedgerSurface(palette: palette)
    }
}

private struct RhythmBreakdownRow: View {
    let icon: String
    let title: String
    let value: String
    let detail: String?
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            if dynamicTypeSize.isAccessibilitySize {
                HStack(spacing: NotebookSpacing.xs) {
                    Image(systemName: icon)
                        .foregroundStyle(palette.secondaryText)
                        .accessibilityHidden(true)
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)
                }
                Text(value)
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    HStack(spacing: NotebookSpacing.xs) {
                        Image(systemName: icon)
                            .foregroundStyle(palette.secondaryText)
                            .accessibilityHidden(true)
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                    }
                    Spacer(minLength: NotebookSpacing.xs)
                    Text(value)
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.trailing)
                }
            }

            if let detail {
                Text(detail)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
