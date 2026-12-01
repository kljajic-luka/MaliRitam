import LittleRhythmCore
import SwiftUI

/// Non-scrolling 7-row linear day-picker strip beneath the Concept C 24-hour ring (`FD #15`, Spec §6.2).
/// Highlights the active day row (or both spanned rows in `"Noćas · od 18:00"`), stacks label above
/// bar at accessibility Dynamic Type sizes, and hosts the one-time `"Dodirni dan ili luk sna"` hint.
struct RhythmConceptCDayStrip: View {
    let rows: [RhythmStripDayRow]
    let spannedDayIndices: [Int]
    let showHint: Bool
    let palette: NurseryPalette
    let locale: AppLocale
    let l10n: L10n
    let now: Date
    let timeZone: TimeZone
    let onSelectDay: (Int) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast

    private var stacksLabelAboveBar: Bool { dynamicTypeSize >= .xxLarge }
    private var inlineLabelWidth: CGFloat { 82 }
    private var sleepColor: Color { contrast == .increased ? palette.sleepAccent : palette.chartDaySleep }
    private var feedColor: Color { contrast == .increased ? palette.feedAccent : palette.chartFeedMarker }
    private var diaperColor: Color { contrast == .increased ? palette.diaperAccent : palette.chartDiaperWet }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            if !stacksLabelAboveBar {
                axisHeaderRow
            }

            VStack(spacing: 2) {
                ForEach(rows) { row in
                    stripRowButton(for: row)
                }
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(l10n.ritamStripSectionTitle)

            if showHint {
                Text(l10n.ritamHintTapDayOrArc)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.top, NotebookSpacing.xs)
                    .accessibilityIdentifier("ritam.strip.hint")
            }
        }
    }

    private var axisHeaderRow: some View {
        let axisStyle: Font.TextStyle = palette.resolvedTheme == .night ? .footnote : .caption2
        return HStack(spacing: NotebookSpacing.sm) {
            Color.clear.frame(width: inlineLabelWidth, height: 1)
            HStack {
                ForEach(["00", "06", "12", "18", "24"], id: \.self) { label in
                    if label != "00" { Spacer(minLength: 0) }
                    Text(label)
                        .font(.number(axisStyle, weight: .medium))
                        .foregroundStyle(palette.secondaryText)
                }
            }
        }
        .padding(.horizontal, NotebookSpacing.xs)
        .accessibilityHidden(true)
    }

    private func stripRowButton(for row: RhythmStripDayRow) -> some View {
        let isHighlighted = spannedDayIndices.contains(row.dayIndex)
        let labelText = RhythmDayFormatters.stripRowLabel(
            for: row.date, dayIndex: row.dayIndex, timeZone: timeZone, locale: locale
        )

        return Button {
            onSelectDay(row.dayIndex)
        } label: {
            Group {
                if stacksLabelAboveBar {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        rowTitleText(labelText, isHighlighted: isHighlighted)
                        stripTimelineBar(for: row)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        rowTitleText(labelText, isHighlighted: isHighlighted)
                            .frame(width: inlineLabelWidth, alignment: .leading)
                        stripTimelineBar(for: row)
                    }
                }
            }
            .padding(.horizontal, NotebookSpacing.xs)
            .padding(.vertical, NotebookSpacing.xs)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .background {
                if isHighlighted {
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.resolvedTheme == .night ? palette.surface : palette.elevatedSurface)
                        .overlay {
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .strokeBorder(
                                    contrast == .increased ? palette.accent : palette.hairline,
                                    lineWidth: contrast == .increased ? 1.0 : 0.5
                                )
                        }
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(
            SerbianFormatter.formatDayHeading(for: row.dateKey, now: now, timeZone: timeZone, locale: locale)
        )
        .accessibilityValue(rowAccessibilityValue(for: row))
        .accessibilityAddTraits(isHighlighted ? .isSelected : [])
        .accessibilityIdentifier("ritam.day.\(row.dayIndex)")
    }

    private func rowTitleText(_ text: String, isHighlighted: Bool) -> some View {
        Text(text)
            .font(.subheadline.weight(isHighlighted ? .semibold : .regular))
            .monospacedDigit()
            .foregroundStyle(isHighlighted ? palette.primaryText : palette.secondaryText)
            .lineLimit(stacksLabelAboveBar ? nil : 1)
            .minimumScaleFactor(stacksLabelAboveBar ? 1.0 : 0.85)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func stripTimelineBar(for row: RhythmStripDayRow) -> some View {
        RhythmStripTimelineCanvas(
            row: row,
            sleepColor: sleepColor,
            feedColor: feedColor,
            diaperColor: diaperColor,
            trackColor: palette.primaryText.opacity(palette.resolvedTheme == .night ? 0.14 : 0.10),
            futureTrackColor: palette.primaryText.opacity(0.04),
            nowColor: palette.primaryText
        )
        .frame(height: 18)
        .accessibilityHidden(true)
    }

    private func rowAccessibilityValue(for row: RhythmStripDayRow) -> String {
        guard row.hasAnyRecords else { return l10n.rhythmClockNoRecordsShort }
        var parts: [String] = []
        if row.totalSleepMinutes > 0 {
            parts.append("\(l10n.ritamLegendSleep): \(l10n.ritamCompactMinutes(row.totalSleepMinutes))")
        }
        if row.feedCount > 0 {
            parts.append(l10n.ritamFeedCountShort(row.feedCount))
        }
        if row.diaperCount > 0 {
            parts.append(l10n.ritamDiaperCountShort(row.diaperCount))
        }
        return parts.joined(separator: ", ")
    }
}

private struct RhythmStripTimelineCanvas: View {
    let row: RhythmStripDayRow
    let sleepColor: Color
    let feedColor: Color
    let diaperColor: Color
    let trackColor: Color
    let futureTrackColor: Color
    let nowColor: Color

    var body: some View {
        Canvas { context, size in
            let barHeight: CGFloat = 10.0
            let barTop = (size.height - barHeight) / 2.0
            let corner = CGSize(width: 3, height: 3)

            if let nowMin = row.nowMinuteOfDay {
                let nowX = xPosition(forMinute: nowMin, width: size.width)
                let pastRect = CGRect(x: 0, y: barTop, width: max(0, nowX), height: barHeight)
                let futureRect = CGRect(x: nowX, y: barTop, width: max(0, size.width - nowX), height: barHeight)
                context.fill(Path(roundedRect: pastRect, cornerSize: corner), with: .color(trackColor))
                context.fill(Path(roundedRect: futureRect, cornerSize: corner), with: .color(futureTrackColor))
            } else {
                let fullRect = CGRect(x: 0, y: barTop, width: size.width, height: barHeight)
                context.fill(Path(roundedRect: fullRect, cornerSize: corner), with: .color(trackColor))
            }

            for block in row.sleepBlocks {
                let startX = xPosition(forMinute: block.startMinute, width: size.width)
                let endX = xPosition(forMinute: block.endMinute, width: size.width)
                let rect = CGRect(x: startX, y: barTop, width: max(2.5, endX - startX), height: barHeight)
                context.fill(Path(roundedRect: rect, cornerSize: corner), with: .color(sleepColor))
            }

            for diaperMin in row.diaperMinutes {
                let posX = xPosition(forMinute: diaperMin, width: size.width)
                let tickRect = CGRect(x: posX - 0.75, y: barTop + barHeight + 1.0, width: 1.5, height: 3.0)
                context.fill(Path(roundedRect: tickRect, cornerRadius: 0.75), with: .color(diaperColor))
            }

            for feedMin in row.feedMinutes {
                let posX = xPosition(forMinute: feedMin, width: size.width)
                let tickRect = CGRect(x: posX - 1.0, y: barTop - 2.0, width: 2.0, height: barHeight + 4.0)
                context.fill(Path(roundedRect: tickRect, cornerRadius: 1.0), with: .color(feedColor))
            }

            if let nowMin = row.nowMinuteOfDay {
                let nowX = xPosition(forMinute: nowMin, width: size.width)
                let nowRect = CGRect(x: nowX - 1.0, y: barTop - 3.0, width: 2.0, height: barHeight + 6.0)
                context.fill(Path(roundedRect: nowRect, cornerRadius: 1.0), with: .color(nowColor))
            }
        }
    }

    private func xPosition(forMinute minute: Double, width: CGFloat) -> CGFloat {
        CGFloat(min(1.0, max(0.0, minute / 1440.0))) * width
    }
}
