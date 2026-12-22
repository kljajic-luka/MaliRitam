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
            hourColor: palette.primaryText.opacity(palette.resolvedTheme == .night ? 0.14 : 0.10),
            nowColor: palette.primaryText.opacity(0.55)
        )
        .frame(height: 28)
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

/// One day from midnight to midnight with the marks of the ring: sleep on top, feeds as dots, diapers as short ticks.
private struct RhythmStripTimelineCanvas: View {
    let row: RhythmStripDayRow
    let sleepColor: Color
    let feedColor: Color
    let diaperColor: Color
    let hourColor: Color
    let nowColor: Color

    var body: some View {
        Canvas { context, size in
            func place(_ minute: Double) -> CGFloat { min(1, max(0, minute / 1440)) * size.width }
            func bar(at left: CGFloat, width: CGFloat, top: CGFloat = 0, height: CGFloat? = nil, _ color: Color) {
                let rect = CGRect(x: left, y: top, width: width, height: height ?? size.height)
                context.fill(Path(roundedRect: rect, cornerRadius: min(4.5, width / 2)), with: .color(color))
            }
            for hour in stride(from: 0.0, through: 24, by: 6) {
                bar(at: min(size.width - 0.5, place(hour * 60)), width: 0.5, hourColor)
            }
            for block in row.sleepBlocks {
                let start = place(block.startMinute)
                bar(at: start, width: max(4, place(block.endMinute) - start), top: 1, height: 9, sleepColor)
            }
            for minute in row.feedMinutes {
                bar(at: place(minute) - 2.8, width: 5.6, top: 13.2, height: 5.6, feedColor)
            }
            for minute in row.diaperMinutes {
                bar(at: place(minute) - 1, width: 2, top: 21.5, height: 5.5, diaperColor)
            }
            if let minute = row.nowMinuteOfDay { bar(at: place(minute) - 0.75, width: 1.5, nowColor) }
        }
    }
}
