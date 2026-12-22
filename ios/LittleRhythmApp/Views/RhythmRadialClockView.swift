import LittleRhythmCore
import SwiftUI

@MainActor
private enum RitamRingFirstDrawState {
    static var hasDrawnOnce = false
}

/// The Still Water dial (`FD #32`, `FL-R1`) on the Concept C ring (`ADR-034`, Spec §6.2, `FD #15`):
/// - One ring with 00 on top: sleep = arc, feed = outer-orbit dot, diaper = inner-edge tick
/// - The shore and the sleep total in the middle. A picked entry takes their place until it is put back
/// - Touch and both arrows pick from the same list, with one tick per new entry. Picking changes no record
/// - Cached `Canvas` in an `Equatable` subview so the 1 Hz centre label never redraws it
/// - Static in `Noćni mir` (Night) and under Reduce Motion (`ADR-031`); draws once per load by Day
/// - VoiceOver: one adjustable element that steps through the entries, with an Audio Graph
public struct RhythmRadialClockView: View {
    public let snapshot: RhythmConceptCSnapshot
    public let windowTitle: String
    public let activeSleep: ActiveSleepDraft?
    public let volumeUnit: VolumeUnit
    public let palette: NurseryPalette
    public let locale: AppLocale
    public let l10n: L10n
    public let timeZone: TimeZone
    public let onTapCenterSummary: () -> Void
    public let onUserInteracted: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    @Environment(\.hapticsEnabled) private var hapticsEnabled
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var drawProgress: CGFloat = RitamRingFirstDrawState.hasDrawnOnce ? 1.0 : 0.0
    @State private var pickedId: String?
    @State private var thumb: CGPoint?
    @State private var scrubDetector = RhythmScrubCrossDetector()
    @State private var pickCount = 0

    public init(
        snapshot: RhythmConceptCSnapshot,
        windowTitle: String,
        activeSleep: ActiveSleepDraft? = nil,
        volumeUnit: VolumeUnit = .ml,
        palette: NurseryPalette,
        locale: AppLocale,
        l10n: L10n,
        timeZone: TimeZone,
        onTapCenterSummary: @escaping () -> Void = {},
        onUserInteracted: @escaping () -> Void = {}
    ) {
        self.snapshot = snapshot
        self.windowTitle = windowTitle
        self.activeSleep = activeSleep
        self.volumeUnit = volumeUnit
        self.palette = palette
        self.locale = locale
        self.l10n = l10n
        self.timeZone = timeZone
        self.onTapCenterSummary = onTapCenterSummary
        self.onUserInteracted = onUserInteracted
    }

    private var isStaticNightOrReduced: Bool { palette.resolvedTheme == .night || reduceMotion }
    private var effectiveDrawProgress: CGFloat { isStaticNightOrReduced ? 1.0 : drawProgress }

    /// Read from the newest data every time, so a running or edited entry never shows old facts.
    private var picked: RhythmConceptCEventRef? { pickedId.flatMap(snapshot.entry) }

    public var body: some View {
        let isLargest = dynamicTypeSize.isAccessibilitySize
        VStack(spacing: isLargest ? NotebookSpacing.sm : 0) {
            dial.frame(maxWidth: isLargest ? 360 : 300)
            if !isLargest { legend }
            entryRow
            if isLargest { legend }
        }
        .haptic(.selection, trigger: pickCount, enabled: hapticsEnabled)
        .task { runInitialDrawIfNeeded() }
        .onChange(of: snapshot.windowStartUtc) { _, _ in pickedId = nil }
        .onChange(of: picked == nil) { _, isGone in if isGone { pickedId = nil } }
    }

    private var legend: some View { RhythmConceptCLegendRow(snapshot: snapshot, palette: palette, l10n: l10n) }

    private var entryRow: some View {
        let hint = snapshot.hasAnyRecords ? l10n.ritamSlideHint : l10n.rhythmClockNoRecordsShort
        return RitamArrowRow(
            earlier: arrow(-1, label: l10n.ritamEarlierEntry, identifier: "ritam.entry.earlier"),
            later: arrow(1, label: l10n.ritamLaterEntry, identifier: "ritam.entry.later"),
            palette: palette, l10n: l10n
        ) {
            Text(picked.map { words(for: $0).line } ?? hint)
                .font(.number(.subheadline, weight: picked == nil ? .regular : .semibold))
                .foregroundStyle(picked == nil ? palette.secondaryText : palette.accent)
                .accessibilityIdentifier("ritam.entry.readout")
        }
    }

    private var dial: some View {
        GeometryReader { proxy in
            let metrics = RhythmConceptCRingMetrics(availableWidth: Double(min(proxy.size.width, proxy.size.height)))
            let side = CGFloat(metrics.canvasSide)

            ZStack {
                RhythmConceptCRingCanvas(model: makeRenderModel(metrics: metrics))
                    .equatable()
                    .frame(width: side, height: side)
                    .mask {
                        Circle()
                            .trim(from: 0, to: max(0.01, effectiveDrawProgress))
                            .stroke(style: StrokeStyle(lineWidth: side, lineCap: .butt))
                            .rotationEffect(.degrees(-90))
                    }
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(l10n.ritamA11yRingLabel), \(windowTitle)")
                    .accessibilityValue(picked.map { words(for: $0).spoken } ?? ringAccessibilitySummary)
                    .accessibilityHint(l10n.ritamA11yRingHint)
                    .accessibilityAdjustableAction { direction in
                        let next = snapshot.entry(from: picked?.id, step: direction == .increment ? 1 : -1)
                        if let next { pick(next) }
                    }
                    .accessibilityIdentifier("ritam.clock.ring")
                    .modifier(audioGraphModifier)

                RhythmRingTouchSurface(
                    isOnRing: { metrics.isWithinRingTouchBand(pointX: Double($0.x), pointY: Double($0.y)) },
                    onTap: { tapRing(at: $0, metrics: metrics) },
                    onSlide: { slide(to: $0, metrics: metrics) }
                )
                .accessibilityHidden(true)

                RhythmConceptCCenterLabel(
                    snapshot: snapshot,
                    windowTitle: windowTitle,
                    picked: picked.map { ($0, words(for: $0)) },
                    activeSleep: activeSleep,
                    clock: clock,
                    palette: palette,
                    l10n: l10n,
                    holeDiameter: CGFloat(metrics.centerHoleDiameter),
                    onTap: { if picked == nil { onTapCenterSummary() } else { pickedId = nil } }
                )

                if let thumb { floatingReadout(at: thumb, metrics: metrics) }
            }
            .frame(width: side, height: side)
            .position(x: proxy.size.width / 2.0, y: proxy.size.height / 2.0)
        }
        .aspectRatio(1, contentMode: .fit)
    }
}

extension RhythmRadialClockView {
    private func makeRenderModel(metrics: RhythmConceptCRingMetrics) -> RhythmConceptCRingRenderModel {
        RhythmConceptCRingRenderModel(
            metrics: metrics,
            sleepBlocks: snapshot.sleepBlocks,
            feedMarkers: snapshot.feedMarkers,
            diaperMarkers: snapshot.diaperMarkers,
            nowMinuteQuantized: snapshot.nowMinuteOfDay.map { Int($0.rounded(.down)) },
            futureStartMinute: snapshot.futureStartMinute.map { Int($0.rounded(.down)) },
            futureEndMinute: snapshot.futureEndMinute.map { Int($0.rounded(.down)) },
            highlightedEventId: picked?.id,
            scrubMinuteQuantized: thumb.map { Int(minute(at: $0, metrics: metrics).rounded()) },
            theme: palette.resolvedTheme,
            increasedContrast: colorSchemeContrast == .increased
        )
    }

    private func minute(at point: CGPoint, metrics: RhythmConceptCRingMetrics) -> Double {
        RhythmConceptCGeometry.minute(
            forPointX: Double(point.x), pointY: Double(point.y), centerX: metrics.centerX, centerY: metrics.centerY)
    }

    /// Over an empty stretch the last picked entry stays, so the middle never flickers between facts and shore.
    private func slide(to point: CGPoint?, metrics: RhythmConceptCRingMetrics) {
        thumb = point
        guard let point else {
            scrubDetector.reset()
            return
        }
        let update = scrubDetector.update(atMinute: minute(at: point, metrics: metrics), in: snapshot)
        if update.didCrossIntoEvent, let entry = update.event { pick(entry) }
    }

    private func tapRing(at point: CGPoint, metrics: RhythmConceptCRingMetrics) {
        let entry = RhythmConceptCGeometry.hitTestEvent(atMinute: minute(at: point, metrics: metrics), in: snapshot)
        if let entry { pick(entry) } else { pickedId = nil }
    }

    private func pick(_ entry: RhythmConceptCEventRef) {
        guard entry.id != pickedId else { return }
        pickedId = entry.id
        pickCount += 1
        onUserInteracted()
    }

    private func arrow(_ direction: Int, label: String, identifier: String) -> RitamArrow {
        let next = snapshot.entry(from: picked?.id, step: direction)
        return RitamArrow(label: label, identifier: identifier, isEnabled: next != nil) {
            guard let next else { return }
            pick(next)
            // Focus stays on the arrow, so VoiceOver says which entry it reached.
            AccessibilityNotification.Announcement(words(for: next).spoken).post()
        }
    }

    private func words(for entry: RhythmConceptCEventRef) -> RhythmEntryWords {
        RhythmDayFormatters.entryWords(entry, volumeUnit: volumeUnit, l10n: l10n, timeZone: timeZone)
    }

    private func runInitialDrawIfNeeded() {
        guard !isStaticNightOrReduced else {
            drawProgress = 1.0
            return
        }
        guard !RitamRingFirstDrawState.hasDrawnOnce else {
            drawProgress = 1.0
            return
        }
        RitamRingFirstDrawState.hasDrawnOnce = true
        let resolved = MotionResolver.resolve(.draw, reduceMotion: reduceMotion, clock: clock)
        withAnimation(resolved.animation) { drawProgress = 1.0 }
    }

    /// Above the thumb: the entry under it, or the hour where nothing was recorded.
    private func floatingReadout(at thumb: CGPoint, metrics: RhythmConceptCRingMetrics) -> some View {
        let position = metrics.floatingReadoutPosition(thumbX: Double(thumb.x), thumbY: Double(thumb.y))
        let minute = minute(at: thumb, metrics: metrics)
        let entry = RhythmConceptCGeometry.hitTestEvent(atMinute: minute, in: snapshot)
        return Text(entry.map { words(for: $0).line } ?? RhythmDayFormatters.formatMinuteClock(minute))
            .font(.number(.footnote, weight: .semibold))
            .foregroundStyle(palette.primaryText)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .dynamicTypeSize(...DynamicTypeSize.accessibility1)
            .padding(.horizontal, NotebookSpacing.sm)
            .padding(.vertical, 6)
            .ritamCardSurface(palette: palette, cornerRadius: NotebookSpacing.controlCornerRadius)
            .position(x: position.x, y: position.y)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private var ringAccessibilitySummary: String {
        guard snapshot.hasAnyRecords else { return l10n.rhythmClockNoRecordsShort }
        var parts: [String] = []
        if snapshot.totalSleepMinutes > 0 {
            parts.append("\(l10n.ritamLegendSleep): \(l10n.ritamCompactMinutes(snapshot.totalSleepMinutes))")
        }
        if snapshot.feedCount > 0 { parts.append(l10n.ritamFeedCountShort(snapshot.feedCount)) }
        if snapshot.diaperCount > 0 { parts.append(l10n.ritamDiaperCountShort(snapshot.diaperCount)) }
        return parts.joined(separator: ", ")
    }

    private var audioGraphModifier: some ViewModifier {
        #if canImport(Accessibility)
        RhythmRingAudioGraphModifier(
            descriptor: RhythmRingAudioGraphDescriptor(
                title: windowTitle,
                summary: ringAccessibilitySummary,
                xAxisTitle: l10n.ritamA11yAudioGraphXAxis,
                yAxisTitle: l10n.ritamA11yAudioGraphYAxis,
                seriesName: l10n.ritamA11ySleepSeriesName,
                noSleepLabel: l10n.rhythmClockNoSleepShort,
                hourlySleepMinutes: snapshot.hourlySleepMinutes
            )
        )
        #else
        EmptyModifier()
        #endif
    }
}
