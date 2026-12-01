import LittleRhythmCore
import SwiftUI

/// Center readout inside the Concept C 24-hour ring (`ADR-034`, Spec §6.2 & `FD #15`).
/// Isolates any live 1 Hz active-sleep updates in a leaf `TimelineView` so the cached
/// `Equatable` ring `Canvas` never redraws on timer ticks.
struct RhythmConceptCCenterLabel: View {
    let snapshot: RhythmConceptCSnapshot
    let windowTitle: String
    let highlightedEvent: RhythmConceptCEventRef?
    let activeSleep: ActiveSleepDraft?
    let clock: any Clock
    let volumeUnit: VolumeUnit
    let palette: NurseryPalette
    let l10n: L10n
    let timeZone: TimeZone
    let holeDiameter: CGFloat
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 3) {
                if let event = highlightedEvent {
                    highlightedEventContent(event)
                } else {
                    defaultSummaryContent
                }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(.horizontal, NotebookSpacing.xs)
            .frame(width: holeDiameter, height: holeDiameter)
            .contentShape(Circle())
        }
        .buttonStyle(CircularPressableButtonStyle())
        .accessibilityLabel(centerAccessibilityLabel)
        .accessibilityHint(l10n.rhythmClockCenterHint)
        .accessibilityIdentifier("ritam.clock.centerSummary")
    }

    private var captionStyle: Font.TextStyle { palette.resolvedTheme == .night ? .footnote : .caption }

    @ViewBuilder
    private var defaultSummaryContent: some View {
        Text(windowTitle)
            .font(.system(captionStyle, weight: .medium))
            .foregroundStyle(palette.secondaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.75)

        if let activeSleep, snapshot.activeSleepStartedAtUtc != nil {
            RhythmCenterLiveSleepTotalText(
                baseCompletedSeconds: completedSleepSeconds,
                activeSleep: activeSleep,
                windowStartUtc: snapshot.windowStartUtc,
                windowCapUtc: snapshot.mode == .tonight ? nil : snapshot.windowEndUtc,
                clock: clock,
                palette: palette,
                l10n: l10n
            )
        } else {
            let heroText =
                snapshot.totalSleepMinutes > 0
                ? l10n.ritamCompactMinutes(snapshot.totalSleepMinutes)
                : "—"
            Text(heroText)
                .heroNumber(.title2, weight: .bold)
                .foregroundStyle(snapshot.totalSleepMinutes > 0 ? palette.primaryText : palette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: heroText)
        }

        if !dynamicTypeSize.isAccessibilitySize {
            let subline = l10n.ritamCenterSubline(
                hasSleep: snapshot.totalSleepMinutes > 0 || snapshot.activeSleepStartedAtUtc != nil,
                feedCount: snapshot.feedCount,
                diaperCount: snapshot.diaperCount
            )
            Text(subline)
                .font(.number(captionStyle, weight: .medium))
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    @ViewBuilder
    private func highlightedEventContent(_ event: RhythmConceptCEventRef) -> some View {
        switch event {
        case .sleep(let block):
            highlightedSleepContent(block)
        case .feed(let marker):
            highlightedPointContent(
                tag: l10n.ritamEventFeedTag, tagColor: palette.tintFeedInk,
                time: SerbianFormatter.formatClock24(marker.occurredAtUtc, in: timeZone),
                detail: RhythmDayFormatters.feedMarkerDetail(marker, volumeUnit: volumeUnit, l10n: l10n)
            )
        case .diaper(let marker):
            highlightedPointContent(
                tag: l10n.ritamEventDiaperTag, tagColor: palette.tintDiaperInk,
                time: SerbianFormatter.formatClock24(marker.occurredAtUtc, in: timeZone),
                detail: RhythmDayFormatters.diaperMarkerDetail(marker, l10n: l10n)
            )
        }
    }

    @ViewBuilder
    private func highlightedSleepContent(_ block: RhythmConceptCSleepBlock) -> some View {
        Text(l10n.ritamEventSleepTag)
            .font(.system(captionStyle, weight: .medium)).foregroundStyle(palette.secondaryText).lineLimit(1)
        if block.isActive, let activeSleep {
            let startClock = SerbianFormatter.formatClock24(block.originalStartUtc, in: timeZone)
            Text("\(l10n.ritamSummarySleepingSince) \(startClock)")
                .font(.number(.subheadline, weight: .bold))
                .foregroundStyle(palette.primaryText).lineLimit(1).minimumScaleFactor(0.75)
            RhythmCenterLiveActiveSpanText(
                activeSleep: activeSleep, clock: clock, palette: palette, l10n: l10n, captionStyle: captionStyle
            )
        } else {
            let startClock = SerbianFormatter.formatClock24(block.originalStartUtc, in: timeZone)
            let endClock = SerbianFormatter.formatClock24(block.originalEndUtc, in: timeZone)
            Text("\(startClock)–\(endClock)")
                .heroNumber(.title3, weight: .bold)
                .foregroundStyle(palette.primaryText).lineLimit(1).minimumScaleFactor(0.72)
            Text(l10n.ritamCompactMinutes(block.fullDurationMinutes))
                .font(.number(captionStyle, weight: .medium)).foregroundStyle(palette.secondaryText).lineLimit(1)
        }
    }

    @ViewBuilder
    private func highlightedPointContent(tag: String, tagColor: Color, time: String, detail: String) -> some View {
        Text(tag).font(.system(captionStyle, weight: .medium)).foregroundStyle(tagColor).lineLimit(1)
        Text(time).heroNumber(.title2, weight: .bold).foregroundStyle(palette.primaryText).lineLimit(1)
        Text(detail).font(.system(captionStyle)).foregroundStyle(palette.secondaryText)
            .lineLimit(1).minimumScaleFactor(0.75)
    }

    private var completedSleepSeconds: TimeInterval {
        snapshot.sleepBlocks.filter { !$0.isActive }.reduce(0.0) { $0 + $1.durationSeconds }
    }

    private var centerAccessibilityLabel: String {
        let sleepPart =
            snapshot.totalSleepMinutes > 0
            ? "\(l10n.ritamCompactMinutes(snapshot.totalSleepMinutes)) \(l10n.rhythmClockSleepUnit)"
            : l10n.rhythmClockNoSleepShort
        var parts = [windowTitle, sleepPart]
        if snapshot.feedCount > 0 { parts.append(l10n.ritamFeedCountShort(snapshot.feedCount)) }
        if snapshot.diaperCount > 0 { parts.append(l10n.ritamDiaperCountShort(snapshot.diaperCount)) }
        return parts.joined(separator: ", ")
    }
}

/// Isolated 1 Hz leaf text for live sleep total in the ring center (Rule R1, never redraws ring Canvas).
private struct RhythmCenterLiveSleepTotalText: View {
    let baseCompletedSeconds: TimeInterval
    let activeSleep: ActiveSleepDraft
    let windowStartUtc: Date
    let windowCapUtc: Date?
    let clock: any Clock
    let palette: NurseryPalette
    let l10n: L10n

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { _ in
            let currentNow = clock.now
            let interval = activeSleep.resolvedCommitInterval(at: currentNow, monotonic: clock.monotonicSample())
            let clippedStart = max(interval.startedAtUtc, windowStartUtc)
            let clippedEnd = windowCapUtc.map { min(interval.endedAtUtc, $0) } ?? interval.endedAtUtc
            let activeSeconds = max(0, clippedEnd.timeIntervalSince(clippedStart))
            let totalSeconds = baseCompletedSeconds + activeSeconds
            let text = totalSeconds > 0 ? l10n.homeDanasCompactDuration(seconds: totalSeconds) : "< 1 min"

            Text(text)
                .heroNumber(.title2, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.72)
                .layoutPriority(1)
                .contentTransition(.identity)
        }
    }
}

/// Isolated 1 Hz leaf text for highlighted active sleep duration (`"već 32 min"`, Rule R1).
private struct RhythmCenterLiveActiveSpanText: View {
    let activeSleep: ActiveSleepDraft
    let clock: any Clock
    let palette: NurseryPalette
    let l10n: L10n
    let captionStyle: Font.TextStyle

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1.0)) { _ in
            let elapsed = activeSleep.elapsedSeconds(at: clock.now, monotonic: clock.monotonicSample())
            let duration = l10n.homeDanasCompactDuration(seconds: elapsed)
            Text("\(l10n.ritamSummaryForDurationPrefix) \(duration)")
                .font(.number(captionStyle, weight: .medium))
                .foregroundStyle(palette.secondaryText)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                .contentTransition(.identity)
        }
    }
}

private struct CircularPressableButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { ButtonBody(configuration: configuration) }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            configuration.label
                .tactilePressEffect(isPressed: configuration.isPressed, resolved: resolved)
                .contentShape(Circle())
        }
    }
}

/// Shape + colour legend matching the Concept C ring (`San` arc bar, `Hranjenje` outer dot, `Pelena` tick).
struct RhythmConceptCLegendRow: View {
    let palette: NurseryPalette
    let l10n: L10n

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast

    private var sleepColor: Color { contrast == .increased ? palette.sleepAccent : palette.chartDaySleep }
    private var feedColor: Color { contrast == .increased ? palette.feedAccent : palette.chartFeedMarker }
    private var diaperColor: Color { contrast == .increased ? palette.diaperAccent : palette.chartDiaperWet }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) { legendItems }
        } else {
            HStack(spacing: NotebookSpacing.md) { legendItems }
        }
    }

    @ViewBuilder
    private var legendItems: some View {
        HStack(spacing: 6) {
            Capsule().fill(sleepColor).frame(width: 14, height: 6).accessibilityHidden(true)
            Text(l10n.ritamLegendSleep).font(.footnote.weight(.medium)).foregroundStyle(palette.secondaryText)
        }
        .accessibilityElement(children: .combine)

        HStack(spacing: 6) {
            Circle().fill(feedColor).frame(width: 8, height: 8).accessibilityHidden(true)
            Text(l10n.ritamLegendFeed).font(.footnote.weight(.medium)).foregroundStyle(palette.secondaryText)
        }
        .accessibilityElement(children: .combine)

        HStack(spacing: 6) {
            Capsule().fill(diaperColor).frame(width: 2.5, height: 10).accessibilityHidden(true)
            Text(l10n.ritamLegendDiaper).font(.footnote.weight(.medium)).foregroundStyle(palette.secondaryText)
        }
        .accessibilityElement(children: .combine)
    }
}
