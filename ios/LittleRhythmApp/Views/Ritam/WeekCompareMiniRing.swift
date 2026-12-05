import LittleRhythmCore
import SwiftUI

/// Compact 24-hour mini-ring reusing Concept C geometry and palette tokens to highlight
/// each night's longest counted stretch and evening feed cluster (`FD #27` spec §4).
struct WeekCompareMiniRing: View, Equatable {
    let stretches: [WeeklyChangeSleepStretch]
    let longestStretchId: String?
    let eveningFeedMinutes: [Double]
    let hasFeedCluster: Bool
    let theme: ResolvedTheme
    let increasedContrast: Bool

    var body: some View {
        let palette = NurseryPalette.palette(for: theme)
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2.0, y: size.height / 2.0)
            let radius = max(10.0, min(size.width, size.height) / 2.0 - 7.8)
            drawTracks(in: context, center: center, radius: radius, palette: palette)
            drawStretches(in: context, center: center, radius: radius, palette: palette)
            drawEveningFeeds(in: context, center: center, radius: radius, palette: palette)
        }
        .frame(width: 44, height: 44)
        .accessibilityHidden(true)
    }

    private func drawTracks(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, palette: NurseryPalette
    ) {
        let dayOpacity = increasedContrast ? 0.28 : 0.18
        let nightOpacity = increasedContrast ? 0.42 : 0.30
        let trackTone = palette.sleepAccent

        var dayPath = Path()
        dayPath.addArc(
            center: center,
            radius: radius,
            startAngle: angle(forMinute: RhythmConceptCBuilder.nightBandEndMinute),
            endAngle: angle(forMinute: RhythmConceptCBuilder.nightBandStartMinute),
            clockwise: false
        )
        context.stroke(
            dayPath, with: .color(trackTone.opacity(dayOpacity)), style: StrokeStyle(lineWidth: 4.5, lineCap: .butt)
        )

        var nightPath = Path()
        nightPath.addArc(
            center: center,
            radius: radius,
            startAngle: angle(forMinute: RhythmConceptCBuilder.nightBandStartMinute),
            endAngle: angle(forMinute: RhythmConceptCBuilder.nightBandEndMinute),
            clockwise: false
        )
        context.stroke(
            nightPath, with: .color(trackTone.opacity(nightOpacity)),
            style: StrokeStyle(lineWidth: 4.5, lineCap: .butt)
        )
    }

    private func drawStretches(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, palette: NurseryPalette
    ) {
        let sleepColor = increasedContrast ? palette.sleepAccent : palette.chartDaySleep
        let ordered = stretches.sorted { ($0.id == longestStretchId ? 1 : 0) < ($1.id == longestStretchId ? 1 : 0) }
        for stretch in ordered {
            let isCounted = stretch.id == longestStretchId
            let secondaryOpacity = theme == .night ? 0.58 : 0.40
            let opacity = isCounted ? 1.0 : secondaryOpacity
            let strokeWidth: CGFloat = isCounted ? 5.5 : 4.0
            let startAngle = angle(forMinute: stretch.startMinuteOfDay)
            let endMinute =
                stretch.wrapsMidnight
                ? stretch.endMinuteOfDay
                : min(1440.0, max(stretch.startMinuteOfDay + 5.0, stretch.endMinuteOfDay))
            let endAngle = angle(forMinute: endMinute)

            var arcPath = Path()
            arcPath.addArc(
                center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: false
            )
            context.stroke(
                arcPath,
                with: .color(sleepColor.opacity(opacity)),
                style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
            )
        }
    }

    private func drawEveningFeeds(
        in context: GraphicsContext, center: CGPoint, radius: CGFloat, palette: NurseryPalette
    ) {
        let feedColor = increasedContrast ? palette.feedAccent : palette.chartFeedMarker
        let orbitRadius = Double(radius) + 5.2
        let dotRadius: CGFloat = hasFeedCluster ? 2.2 : 1.7
        for minute in eveningFeedMinutes {
            let point = RhythmConceptCGeometry.pointOnCircle(
                centerX: Double(center.x), centerY: Double(center.y), radius: orbitRadius, minute: minute
            )
            let rect = CGRect(
                x: point.x - dotRadius, y: point.y - dotRadius, width: dotRadius * 2.0, height: dotRadius * 2.0
            )
            context.fill(Path(ellipseIn: rect), with: .color(feedColor))
        }
    }

    private func angle(forMinute minute: Double) -> Angle {
        Angle.radians(RhythmConceptCGeometry.radians(forMinute: minute))
    }
}

/// One night + evening day cell inside a 7-day comparison week card.
struct WeekCompareDayCell: View {
    let night: WeeklyChangeNightRecord
    let evening: WeeklyChangeEveningRecord?
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let weekday = l10n.weeklyChangeShortWeekday(date: night.date, timeZone: timeZone)
        let durationLabel =
            night.longestStretch.map { l10n.weeklyChangeDuration($0.durationMinutes) } ?? l10n.weeklyChangeNoNightsDash
        VStack(spacing: NotebookSpacing.xxs) {
            Text(weekday)
                .calmCaption(.caption, design: .rounded, weight: .medium)
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
            WeekCompareMiniRing(
                stretches: night.allSleeps,
                longestStretchId: night.longestStretch?.id,
                eveningFeedMinutes: evening?.feedMinutesOfDay ?? [],
                hasFeedCluster: evening?.hasCluster == true,
                theme: palette.resolvedTheme,
                increasedContrast: contrast == .increased
            )
            .equatable()
            Text(durationLabel)
                .calmCaption(.caption, design: .rounded, weight: .semibold)
                .monospacedDigit()
                .foregroundStyle(night.longestStretch != nil ? palette.primaryText : palette.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, NotebookSpacing.xxs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(l10n.weeklyChangeNightA11y(night: night, evening: evening, now: now, timeZone: timeZone))
    }
}
