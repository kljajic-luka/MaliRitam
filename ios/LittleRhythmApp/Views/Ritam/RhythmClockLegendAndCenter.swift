import LittleRhythmCore
import SwiftUI

struct RhythmClockCenterSummary: View {
    let selectedDay: RhythmDaySummary?
    let palette: NurseryPalette
    let locale: AppLocale
    let l10n: L10n
    let timeZone: TimeZone
    let holeDiameter: CGFloat
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    private var dayTitle: String {
        guard let day = selectedDay else { return "—" }
        return RhythmDayFormatters.chipTitle(for: day, timeZone: timeZone, locale: locale)
    }

    private var heroSleepValue: String {
        guard let day = selectedDay, !day.sleepArcs.isEmpty else { return "—" }
        return formattedSleepHours(day.totalSleepHours)
    }

    private var secondaryLine: String {
        guard let day = selectedDay else { return l10n.rhythmClockNoRecordsShort }
        if day.feedCount > 0 {
            return RhythmDayFormatters.feedSummaryText(for: day, locale: locale)
        }
        return day.sleepArcs.isEmpty ? l10n.rhythmClockNoRecordsShort : l10n.rhythmClockSleepUnit
    }

    private var hasFeeds: Bool { (selectedDay?.feedCount ?? 0) > 0 }
    private var hasSleep: Bool { !(selectedDay?.sleepArcs.isEmpty ?? true) }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 2) {
                Text(dayTitle)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)

                Text(heroSleepValue)
                    .heroNumber(.title2, weight: .bold)
                    .foregroundStyle(hasSleep ? palette.primaryText : palette.secondaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                    .motion(.number, value: heroSleepValue)

                if !dynamicTypeSize.isAccessibilitySize {
                    Text(secondaryLine)
                        .font(hasFeeds ? .number(.caption2, weight: .medium) : .caption2)
                        .foregroundStyle(hasFeeds ? palette.tintFeedInk : palette.secondaryText)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                        .motion(.number, value: secondaryLine)
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(.horizontal, NotebookSpacing.xs)
            .frame(width: holeDiameter, height: holeDiameter)
            .background(Circle().fill(palette.surface))
            .overlay(Circle().stroke(palette.border.opacity(0.8), lineWidth: 1))
        }
        .buttonStyle(CircularPressableButtonStyle())
        .accessibilityLabel(centerAccessibilityLabel)
        .accessibilityHint(l10n.rhythmClockCenterHint)
        .accessibilityIdentifier("ritam.clock.centerSummary")
    }

    private var centerAccessibilityLabel: String {
        guard let day = selectedDay else { return l10n.rhythmClockNoRecordsShort }
        let sleepPart =
            day.sleepArcs.isEmpty
            ? l10n.rhythmClockNoSleepShort
            : "\(formattedSleepHours(day.totalSleepHours)) \(l10n.rhythmClockSleepUnit)"
        if day.feedCount > 0 {
            let feedPart = RhythmDayFormatters.feedSummaryText(for: day, locale: locale)
            return "\(dayTitle), \(sleepPart), \(feedPart)"
        }
        return "\(dayTitle), \(sleepPart)"
    }

    private func formattedSleepHours(_ hours: Double) -> String {
        let formatted = String(format: "%.1f", hours)
        let localized = locale == .srLatn ? formatted.replacingOccurrences(of: ".", with: ",") : formatted
        return "\(localized) h"
    }
}

/// Circular variant of ADR-024 `press` button style so hit-testing stays strictly inside the center hole
/// and never overlaps inner concentric clock rings 5–6 at diagonal corners.
private struct CircularPressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { ButtonBody(configuration: configuration) }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            configuration.label
                .scaleEffect(configuration.isPressed ? resolved.scaleOnPress : 1.0)
                .opacity(configuration.isPressed ? resolved.opacityOnPress : 1.0)
                .animation(resolved.animation, value: configuration.isPressed)
                .contentShape(Circle())
        }
    }
}

struct RhythmLegendItem: Identifiable {
    let color: Color
    let title: String

    var id: String { title }
}

struct RhythmLegendRow: View {
    let items: [RhythmLegendItem]
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                ForEach(items) { item in legendBadge(color: item.color, title: item.title) }
            }
        } else {
            HStack(spacing: NotebookSpacing.md) {
                ForEach(items) { item in legendBadge(color: item.color, title: item.title) }
                Spacer(minLength: 0)
            }
        }
    }

    private func legendBadge(color: Color, title: String) -> some View {
        HStack(spacing: NotebookSpacing.xs) {
            Circle().fill(color).frame(width: 10, height: 10).accessibilityHidden(true)
            Text(title).font(.footnote.weight(.medium)).foregroundStyle(palette.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }
}
