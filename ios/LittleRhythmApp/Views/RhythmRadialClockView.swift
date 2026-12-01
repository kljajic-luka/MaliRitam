import LittleRhythmCore
import SwiftUI

@MainActor
private enum RitamRingFirstDrawState {
    static var hasDrawnOnce = false
}

/// Concept C 24-hour radial rhythm ring (`ADR-034`, Spec §6.2, `FD #15`):
/// - Single 240–272 pt ring, 18 pt round-cap stroke over a 20% track (`00/06/12/18` muted)
/// - Shape + colour encoding: sleep = arc, feed = outer-orbit dot, diaper = inner-edge tick
/// - Cached `Canvas` in an `Equatable` subview so the 1 Hz centre label never redraws it
/// - Static in `Noćni mir` (Night) and under Reduce Motion (`ADR-031`); draws once per load by Day
/// - Scrubbing fires `selectTick` strictly on event crossings with a floating readout 50 pt above thumb
/// - VoiceOver Audio Graph via `AXChartDescriptorRepresentable`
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

    @State private var drawProgress: CGFloat = RitamRingFirstDrawState.hasDrawnOnce ? 1.0 : 0.0
    @State private var highlightedEvent: RhythmConceptCEventRef?
    @State private var revertTask: Task<Void, Never>?
    @State private var isScrubbing = false
    @State private var scrubThumbPoint: CGPoint = .zero
    @State private var scrubMinute: Double?
    @State private var scrubDetector = RhythmScrubCrossDetector()
    @State private var eventSelectHapticCount = 0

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

    public var body: some View {
        GeometryReader { proxy in
            let metrics = RhythmConceptCRingMetrics(availableWidth: Double(min(proxy.size.width, proxy.size.height)))
            let side = CGFloat(metrics.canvasSide)
            let renderModel = makeRenderModel(metrics: metrics)

            ZStack {
                RhythmConceptCRingCanvas(model: renderModel)
                    .equatable()
                    .frame(width: side, height: side)
                    .mask {
                        if effectiveDrawProgress < 1.0 {
                            Circle()
                                .trim(from: 0, to: max(0.01, effectiveDrawProgress))
                                .stroke(style: StrokeStyle(lineWidth: side, lineCap: .butt))
                                .rotationEffect(.degrees(-90))
                        } else {
                            Rectangle()
                        }
                    }
                    .contentShape(
                        RingAnnulusShape(
                            innerRadius: CGFloat(metrics.innerTouchRadius),
                            outerRadius: CGFloat(metrics.outerTouchRadius)
                        ),
                        eoFill: true
                    )
                    .gesture(ringInteractionGesture(metrics: metrics))
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(l10n.ritamA11yRingLabel), \(windowTitle)")
                    .accessibilityValue(ringAccessibilitySummary)
                    .accessibilityHint(l10n.ritamA11yRingHint)
                    .modifier(audioGraphModifier)

                RhythmConceptCCenterLabel(
                    snapshot: snapshot,
                    windowTitle: windowTitle,
                    highlightedEvent: highlightedEvent,
                    activeSleep: activeSleep,
                    clock: clock,
                    volumeUnit: volumeUnit,
                    palette: palette,
                    l10n: l10n,
                    timeZone: timeZone,
                    holeDiameter: CGFloat(metrics.centerHoleDiameter),
                    onTap: {
                        clearHighlight()
                        onTapCenterSummary()
                    }
                )

                if isScrubbing, let minute = scrubMinute {
                    floatingScrubReadout(minute: minute, metrics: metrics)
                }
            }
            .frame(width: side, height: side)
            .position(x: proxy.size.width / 2.0, y: proxy.size.height / 2.0)
        }
        .frame(maxWidth: 360)
        .aspectRatio(1, contentMode: .fit)
        .haptic(.selection, trigger: eventSelectHapticCount, enabled: hapticsEnabled)
        .task { runInitialDrawIfNeeded() }
        .onChange(of: snapshot.mode) { _, _ in clearHighlight() }
        .onChange(of: snapshot.dateKey) { _, _ in clearHighlight() }
        .onDisappear {
            revertTask?.cancel()
            isScrubbing = false
            scrubMinute = nil
            scrubDetector.reset()
        }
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
            highlightedEventId: highlightedEvent?.id,
            scrubMinuteQuantized: isScrubbing ? scrubMinute.map { Int($0.rounded()) } : nil,
            theme: palette.resolvedTheme,
            increasedContrast: colorSchemeContrast == .increased
        )
    }

    private func ringInteractionGesture(metrics: RhythmConceptCRingMetrics) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                let movement = hypot(value.translation.width, value.translation.height)
                guard isScrubbing || movement >= 8.0 else { return }
                let minute = RhythmConceptCGeometry.minute(
                    forPointX: Double(value.location.x), pointY: Double(value.location.y),
                    centerX: metrics.centerX, centerY: metrics.centerY
                )
                if !isScrubbing {
                    isScrubbing = true
                    revertTask?.cancel()
                    scrubDetector.reset()
                    onUserInteracted()
                }
                scrubThumbPoint = value.location
                scrubMinute = minute
                let update = scrubDetector.update(atMinute: minute, in: snapshot)
                highlightedEvent = update.event
                if update.didCrossIntoEvent { eventSelectHapticCount += 1 }
            }
            .onEnded { value in
                let movement = hypot(value.translation.width, value.translation.height)
                if isScrubbing || movement >= 8.0 {
                    isScrubbing = false
                    scrubMinute = nil
                    scrubDetector.reset()
                    if highlightedEvent != nil { scheduleAutoRevert() }
                    return
                }
                handleRingTap(at: value.location, metrics: metrics)
            }
    }

    private func handleRingTap(at point: CGPoint, metrics: RhythmConceptCRingMetrics) {
        let minute = RhythmConceptCGeometry.minute(
            forPointX: Double(point.x), pointY: Double(point.y),
            centerX: metrics.centerX, centerY: metrics.centerY
        )
        if let hit = RhythmConceptCGeometry.hitTestEvent(atMinute: minute, in: snapshot) {
            onUserInteracted()
            highlightedEvent = hit
            eventSelectHapticCount += 1
            scheduleAutoRevert()
        } else {
            clearHighlight()
        }
    }

    private func scheduleAutoRevert() {
        revertTask?.cancel()
        revertTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(6))
            guard !Task.isCancelled else { return }
            highlightedEvent = nil
        }
    }

    private func clearHighlight() {
        revertTask?.cancel()
        highlightedEvent = nil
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

    private func floatingScrubReadout(minute: Double, metrics: RhythmConceptCRingMetrics) -> some View {
        let pos = metrics.floatingReadoutPosition(
            thumbX: Double(scrubThumbPoint.x), thumbY: Double(scrubThumbPoint.y)
        )
        return Text(scrubReadoutText(minute: minute))
            .font(.number(.footnote, weight: .semibold))
            .foregroundStyle(palette.primaryText)
            .lineLimit(1)
            .padding(.horizontal, NotebookSpacing.sm)
            .padding(.vertical, 6)
            .ritamCardSurface(palette: palette, cornerRadius: NotebookSpacing.controlCornerRadius)
            .position(x: CGFloat(pos.x), y: CGFloat(pos.y))
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func scrubReadoutText(minute: Double) -> String {
        switch highlightedEvent {
        case .sleep(let block):
            let start = SerbianFormatter.formatClock24(block.originalStartUtc, in: timeZone)
            let end = SerbianFormatter.formatClock24(block.originalEndUtc, in: timeZone)
            let duration = l10n.ritamCompactMinutes(block.fullDurationMinutes)
            return "\(start)–\(end) · \(duration)"
        case .feed(let marker):
            let time = SerbianFormatter.formatClock24(marker.occurredAtUtc, in: timeZone)
            return "\(time) · \(RhythmDayFormatters.feedMarkerDetail(marker, volumeUnit: volumeUnit, l10n: l10n))"
        case .diaper(let marker):
            let time = SerbianFormatter.formatClock24(marker.occurredAtUtc, in: timeZone)
            return "\(time) · \(RhythmDayFormatters.diaperMarkerDetail(marker, l10n: l10n))"
        case nil:
            return RhythmDayFormatters.formatMinuteClock(minute)
        }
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
                hourlySleepMinutes: snapshot.hourlySleepMinutes,
                locale: locale
            )
        )
        #else
        EmptyModifier()
        #endif
    }
}

#if canImport(Accessibility)
private struct RhythmRingAudioGraphModifier: ViewModifier {
    let descriptor: RhythmRingAudioGraphDescriptor
    func body(content: Content) -> some View { content.accessibilityChartDescriptor(descriptor) }
}
#endif

private struct RingAnnulusShape: Shape {
    let innerRadius: CGFloat
    let outerRadius: CGFloat

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        var path = Path()
        path.addEllipse(
            in: CGRect(
                x: center.x - outerRadius, y: center.y - outerRadius,
                width: outerRadius * 2.0, height: outerRadius * 2.0
            )
        )
        path.addEllipse(
            in: CGRect(
                x: center.x - innerRadius, y: center.y - innerRadius,
                width: innerRadius * 2.0, height: innerRadius * 2.0
            )
        )
        return path
    }
}
