import LittleRhythmCore
import SwiftUI

/// Center readout inside the Concept C 24-hour ring (`ADR-034`, Spec §6.2 & `FD #15`).
/// Isolates any live 1 Hz active-sleep updates in a leaf `TimelineView` so the cached
/// `Equatable` ring `Canvas` never redraws on timer ticks.
struct RhythmConceptCCenterLabel: View {
    let snapshot: RhythmConceptCSnapshot
    let windowTitle: String
    /// The picked entry with its words. Its facts take the place of the shore.
    let picked: (entry: RhythmConceptCEventRef, words: RhythmEntryWords)?
    let activeSleep: ActiveSleepDraft?
    let clock: any Clock
    let palette: NurseryPalette
    let l10n: L10n
    let holeDiameter: CGFloat
    let onTap: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isNight: Bool { palette.resolvedTheme == .night }
    private var showsShore: Bool {
        picked == nil && snapshot.hasAnyRecords && !dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        Button(action: onTap) {
            VStack(spacing: 3) {
                if let picked {
                    facts(of: picked.entry, picked.words)
                } else {
                    dayTotal
                }
                if showsShore { Spacer(minLength: 0) }
            }
            .dynamicTypeSize(...DynamicTypeSize.xLarge)
            .padding(.horizontal, NotebookSpacing.xs)
            .padding(.top, showsShore ? holeDiameter * 0.15 : 0)
            .frame(width: holeDiameter, height: holeDiameter)
            .background { if showsShore { RitamShoreRingArt(diameter: holeDiameter, palette: palette) } }
            // Without this the press animation fades the facts and the total through each other.
            .transaction(value: picked?.entry.id) { $0.animation = nil }
            .contentShape(Circle())
        }
        .buttonStyle(CircularPressableButtonStyle())
        .accessibilityLabel(picked?.words.spoken ?? daySummary)
        .accessibilityHint(picked == nil ? l10n.rhythmClockCenterHint : l10n.ritamBackToSummary)
        .accessibilityIdentifier("ritam.clock.centerSummary")
    }

    @ViewBuilder
    private var dayTotal: some View {
        if snapshot.hasAnyRecords {
            caption(l10n.ritamSleepLogged)
            if let activeSleep, snapshot.activeSleepStartedAtUtc != nil {
                RhythmCenterLiveSleepTotalText(
                    baseCompletedSeconds: snapshot.sleepSecondsBesidesActive,
                    activeSleep: activeSleep,
                    windowStartUtc: snapshot.windowStartUtc,
                    windowCapUtc: snapshot.mode == .tonight ? nil : snapshot.windowEndUtc,
                    clock: clock,
                    palette: palette,
                    l10n: l10n
                )
            } else {
                completedTotal
            }
        } else {
            caption(l10n.rhythmClockNoRecordsShort)
        }
    }

    private var completedTotal: some View {
        let total = snapshot.totalSleepMinutes > 0 ? l10n.ritamCompactMinutes(snapshot.totalSleepMinutes) : "—"
        let motion = MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock)
        return Text(total)
            .heroNumber(.title2, weight: .bold)
            .foregroundStyle(snapshot.totalSleepMinutes > 0 ? palette.primaryText : palette.secondaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .contentTransition(motion.allowsNumericTransition && !isNight ? .numericText() : .identity)
            .animation(isNight ? nil : motion.animation, value: total)
    }

    @ViewBuilder
    private func facts(of entry: RhythmConceptCEventRef, _ words: RhythmEntryWords) -> some View {
        switch entry {
        case .sleep(let block):
            caption(words.kind)
            factTime(words.time, style: block.isRunning ? .headline : .title3)
            if let length = words.detail { caption(length) }
            if block.isBridgedAcrossMidnight { caption(l10n.ritamAcrossMidnight) }
        case .feed, .diaper:
            let isFeed = if case .feed = entry { true } else { false }
            caption(words.kind, color: isFeed ? palette.tintFeedInk : palette.tintDiaperInk)
            factTime(words.time, style: .title2)
            if let detail = words.detail { caption(detail) }
        }
    }

    private var captionStyle: Font.TextStyle { isNight ? .footnote : .caption }

    private func caption(_ text: String, color: Color? = nil) -> some View {
        Text(text).font(.number(captionStyle, weight: .medium)).foregroundStyle(color ?? palette.secondaryText)
            .lineLimit(1).minimumScaleFactor(0.75)
    }

    private func factTime(_ text: String, style: Font.TextStyle) -> some View {
        Text(text).heroNumber(style, weight: .bold).foregroundStyle(palette.primaryText)
            .lineLimit(1).minimumScaleFactor(0.72)
    }

    private var daySummary: String {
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

/// Shape and colour of the marks on the ring, with the counts, so the middle only needs the sleep total.
struct RhythmConceptCLegendRow: View {
    let snapshot: RhythmConceptCSnapshot
    let palette: NurseryPalette
    let l10n: L10n

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @ScaledMetric(relativeTo: .footnote) private var unit = 1.0  // The marks grow with their words.

    var body: some View {
        let isLargest = dynamicTypeSize.isAccessibilitySize
        let layout =
            isLargest
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: NotebookSpacing.xs))
            : AnyLayout(HStackLayout(spacing: NotebookSpacing.md))
        let strong = contrast == .increased
        layout {
            item(l10n.ritamLegendSleep, 14, 6, strong ? palette.sleepAccent : palette.chartDaySleep)
            item(l10n.ritamFeedsLegend(snapshot.feedCount), 8, 8, strong ? palette.feedAccent : palette.chartFeedMarker)
            item(
                l10n.ritamDiapersLegend(snapshot.diaperCount), 2.5, 10,
                strong ? palette.diaperAccent : palette.chartDiaperWet)
        }
    }

    private func item(_ text: String, _ width: Double, _ height: Double, _ color: Color) -> some View {
        let isLargest = dynamicTypeSize.isAccessibilitySize
        return HStack(spacing: 6) {
            Capsule().fill(color).frame(width: width * unit, height: height * unit)
                .frame(width: isLargest ? 14 * unit : nil).accessibilityHidden(true)
            Text(text).font(.number(.footnote, weight: .medium)).foregroundStyle(palette.secondaryText)
                .lineLimit(isLargest ? nil : 1).minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
    }
}
