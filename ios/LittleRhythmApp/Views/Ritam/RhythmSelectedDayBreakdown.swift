import LittleRhythmCore
import SwiftUI

struct RhythmSelectedDayBreakdown: View {
    let selectedDay: RhythmDaySummary?
    /// The same day as the dial counts it, so the card and the ring never name two totals.
    let dial: RhythmConceptCSnapshot
    let volumeUnit: VolumeUnit
    let tummyTimeTitle: String
    let palette: NurseryPalette
    let locale: AppLocale
    let now: Date
    let timeZone: TimeZone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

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
                .titleRounded(.headline, weight: .semibold)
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
                icon: "moon.zzz.fill", chipFill: palette.tintSleep, chipInk: palette.tintSleepInk,
                title: pick("San", "Sleep"), value: RhythmDayFormatters.sleepSummaryText(for: dial, locale: locale),
                isNumericValue: !dial.sleepBlocks.isEmpty,
                detail: RhythmDayFormatters.sleepBreakdownDetail(for: dial, locale: locale),
                allowsNumericTransition: allowsNumericTransition, palette: palette
            )
            NotebookHairlineDivider(palette: palette)
            RhythmBreakdownRow(
                icon: "drop.fill", chipFill: palette.tintFeed, chipInk: palette.tintFeedInk,
                title: pick("Hranjenje", "Feeds"),
                value: RhythmDayFormatters.feedSummaryText(for: day, locale: locale),
                isNumericValue: day.feedCount > 0,
                detail: RhythmDayFormatters.feedVolumeDetail(for: day, volumeUnit: volumeUnit, locale: locale),
                allowsNumericTransition: allowsNumericTransition, palette: palette
            )
            NotebookHairlineDivider(palette: palette)
            RhythmBreakdownRow(
                icon: "leaf.fill", chipFill: palette.tintDiaper, chipInk: palette.tintDiaperInk,
                title: pick("Pelene", "Diapers"),
                value: RhythmDayFormatters.diaperSummaryText(for: day, locale: locale),
                isNumericValue: day.totalDiapers > 0,
                detail: RhythmDayFormatters.diaperBreakdownDetail(for: day, locale: locale),
                allowsNumericTransition: allowsNumericTransition, palette: palette
            )
            if day.tummyTimeCount > 0 {
                NotebookHairlineDivider(palette: palette)
                RhythmBreakdownRow(
                    icon: "figure.play", chipFill: palette.elevatedSurface, chipInk: palette.accent,
                    title: tummyTimeTitle, value: "\(day.tummyTimeMinutes) min", isNumericValue: true,
                    detail: nil, allowsNumericTransition: allowsNumericTransition, palette: palette
                )
            }
        }
        .notebookLedgerSurface(palette: palette)
    }
}

private struct RhythmBreakdownRow: View {
    let icon: String
    let chipFill: Color
    let chipInk: Color
    let title: String
    let value: String
    let isNumericValue: Bool
    let detail: String?
    let allowsNumericTransition: Bool
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            if dynamicTypeSize.isAccessibilitySize {
                HStack(spacing: NotebookSpacing.xs) {
                    iconChip
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)
                }
                valueText
            } else {
                HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                    HStack(spacing: NotebookSpacing.xs) {
                        iconChip
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                    }
                    Spacer(minLength: NotebookSpacing.xs)
                    valueText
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

    private var iconChip: some View {
        ZStack {
            Circle()
                .fill(chipFill)
            Image(systemName: icon)
                .font(.footnote.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(chipInk)
        }
        .frame(width: 28, height: 28)
        .accessibilityHidden(true)
    }

    private var valueText: some View {
        Text(value)
            .font(isNumericValue ? .number(.body, weight: .semibold) : .body.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(isNumericValue ? palette.primaryText : palette.secondaryText)
            .contentTransition(allowsNumericTransition && isNumericValue ? .numericText() : .identity)
            .motion(.number, value: value)
    }
}
