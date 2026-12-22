import LittleRhythmCore
import SwiftUI

/// Shared Home Hero hedgehog slot (`88–104 pt`, Spec §6.1 & §7) with ground shadow and the only mascot tap target:
/// purr haptic (`hedgehogPurr`) plus the rig's ear wiggle + happy eyes by day, slower breath at night.
struct HeroHedgehogSlot: View {
    let state: MascotState
    let palette: NurseryPalette
    var size: CGFloat = 92
    var suppressContinuousMotion: Bool = false
    var moment: MascotMoment?
    var momentKey: String?
    var onMomentPlayed: ((MascotMoment) -> Void)?

    @Environment(\.hapticsEnabled) private var hapticsEnabled
    @Environment(\.motionClock) private var clock
    @State private var tapCount = 0

    private var isNight: Bool { palette.resolvedTheme == .night }
    private var groundShadowColor: Color {
        isNight ? Color(hex: 0x050706, alpha: 0.42) : Color(hex: 0x2D2433, alpha: 0.13)
    }

    var body: some View {
        Button {
            NurseryHaptics.shared.playHedgehogPurr(enabled: hapticsEnabled, clock: clock)
            tapCount += 1
        } label: {
            ZStack(alignment: .bottom) {
                Ellipse().fill(groundShadowColor).frame(width: size * 0.70, height: 10).blur(radius: 4).offset(y: 2)
                MascotView(
                    state: state, palette: palette, size: size, suppressContinuousMotion: suppressContinuousMotion,
                    moment: moment, momentKey: momentKey, tapCount: tapCount, onMomentPlayed: onMomentPlayed
                )
                // Dimmed like the painted night around it.
                .saturation(isNight ? 0.85 : 1).colorMultiply(Color(white: isNight ? 0.78 : 1))
            }
            .frame(width: size, height: size + 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .standsOnHomeShore(size: size)
        .accessibilityHidden(true)
    }
}

/// Sizes of the open Home hero (`FD #32`, `ADR-043`): the readout sits directly on the scene, hedgehog below it.
enum HomeOpenHeroMetrics {
    static let hedgehogSize: CGFloat = 116
    static let emptyHedgehogSize: CGFloat = 176
    /// From AX3 the hedgehog is hidden and the readout reads from the leading edge, as before.
    static func showsHedgehog(_ size: DynamicTypeSize) -> Bool { size < .accessibility3 }
}

/// The open Home hero frame shared by the idle readout and the empty state: no card surface, the text above
/// the hedgehog, both centred, so the readout keeps its place when records arrive (`FD #32` FL-D1).
struct HomeOpenHeroFrame<Readout: View, Hedgehog: View>: View {
    var room = HomeHeroRoom()
    @ViewBuilder var readout: Readout
    @ViewBuilder var hedgehog: Hedgehog

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let centred = HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize)
        VStack(alignment: centred ? .center : .leading, spacing: NotebookSpacing.md) {
            readout.multilineTextAlignment(centred ? .center : .leading).endsHomeShoreWords()
            if centred { hedgehog.padding(.top, room.above).padding(.bottom, room.below) }
        }
        .frame(maxWidth: .infinity, alignment: centred ? .center : .leading)
        .padding(.top, NotebookSpacing.xs)
    }
}

/// Home idle hero (`ADR-034` Spec §6.1, opened by `FD #32` / `ADR-043`): the `"Od hranjenja"` tabular readout
/// directly on the scene with the hedgehog below it (hidden at AX3+). No card surface.
struct HomeOpenHero: View {
    let summary: HomeDanasSummary
    let volumeUnit: VolumeUnit
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette
    var isSettlingFirstLog: Bool = false
    /// The event behind the live Undo pill, if it was just created (drives witness / wake, Spec §7).
    var recentCommit: BabyEvent?
    var room = HomeHeroRoom()

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AppStorage("mascot.lastMorningWaveDay") private var lastMorningWaveDay = ""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var mascotState: MascotState {
        isSettlingFirstLog ? .resting : (palette.resolvedTheme == .night ? .sleeping : .idle)
    }

    var body: some View {
        let presentation = summary.feedHeroPresentation(nightClock: palette.resolvedTheme == .night)
        let isStale = presentation.isStale
        let isNightClock: Bool = {
            if case .nightClock = presentation { return true }
            return false
        }()
        let heroLabel = isNightClock ? l10n.homeHeroNightLastFeedLabel : l10n.homeHeroSinceFeedLabel
        let heroValue = feedHeroText(for: presentation)
        let anchorText: String? = {
            if case .relative(_, let anchor?) = presentation { return l10n.feedAnchorQualifier(anchor) }
            return nil
        }()
        let subLine = isNightClock ? feedSubLineDetail : feedSubLine
        let readoutState = HomeHeroReadoutState(heroValue: heroValue, anchorText: anchorText, subLine: subLine)
        let spokenValue =
            isNightClock ? l10n.homeHeroNightLastFeedSentence(clock: heroValue) : "\(heroLabel) · \(heroValue)"

        let centred = HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize)
        HomeOpenHeroFrame(room: room) {
            // The value owns its line, so a qualifier or a detail line never moves it.
            VStack(alignment: centred ? .center : .leading, spacing: NotebookSpacing.xxs) {
                Text(heroLabel)
                    .font(.subheadline.weight(.medium)).foregroundStyle(palette.sceneLabel)
                    .fixedSize(horizontal: false, vertical: true)
                Text(heroValue)
                    .modifier(
                        HomeSceneDigits(
                            size: isStale ? nil : (isNightClock ? 60 : 46), style: isStale ? .title2 : .largeTitle,
                            weight: isStale ? .semibold : .bold)
                    )
                    .foregroundStyle(palette.primaryText).fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
                if let anchorText {
                    Text(anchorText)
                        .font(.footnote).foregroundStyle(palette.sceneLabel)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                        .transition(.opacity)
                }
                if let subLine {
                    Text(subLine)
                        .font(.subheadline).monospacedDigit().foregroundStyle(palette.sceneLabel)
                        .fixedSize(horizontal: false, vertical: true)
                        .contentTransition(.opacity)
                        .transition(.opacity)
                }
            }
            .motion(.number, value: readoutState)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(subLine.map { "\(spokenValue), \($0)" } ?? spokenValue)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("home.hero")
        } hedgehog: {
            let moment = heroMoment
            HeroHedgehogSlot(
                state: mascotState, palette: palette, size: HomeOpenHeroMetrics.hedgehogSize,
                suppressContinuousMotion: isSettlingFirstLog, moment: moment?.moment, momentKey: moment?.key,
                onMomentPlayed: { played in
                    if played == .wave, let key = moment?.key { lastMorningWaveDay = key }
                }
            )
        }
    }

    /// Spec §7: wake after a sleep stop, witness after a feed/diaper log, else the once-per-morning wave.
    private var heroMoment: (moment: MascotMoment, key: String)? {
        let now = clock.now
        if let recentCommit, now.timeIntervalSince(recentCommit.createdAtUtc) < MascotDirector.recentCommitSeconds {
            if case .sleep(let details) = recentCommit.payload {
                guard MascotDirector.isLiveSleepStop(endedAt: details.endedAtUtc, createdAt: recentCommit.createdAtUtc)
                else { return nil }
                return (.wake, recentCommit.id.uuidString)
            }
            if MascotDirector.reaction(toCommitted: recentCommit.kind, createdAt: recentCommit.createdAtUtc, now: now)
                == .witness
            {
                return (.witness, recentCommit.id.uuidString)
            }
        }
        let conditions = MascotConditions(
            isNightCalm: palette.resolvedTheme == .night || MotionResolver.isNightCalm(clock: clock),
            reduceMotion: reduceMotion
        )
        guard !isSettlingFirstLog,
            MascotDirector.shouldWaveThisMorning(
                now: now, timeZone: clock.timeZone, lastWaveDayKey: lastMorningWaveDay, conditions: conditions)
        else { return nil }
        return (.wave, MascotDirector.dayKey(now, timeZone: clock.timeZone))
    }

    private func feedHeroText(for presentation: HomeFeedHeroPresentation) -> String {
        switch presentation {
        case .empty: return "—"
        case .relative(let elapsedSeconds, _): return l10n.homeDanasCompactDuration(seconds: elapsedSeconds)
        case .nightClock(let effectiveDateUtc): return SerbianFormatter.formatClock24(effectiveDateUtc, in: timeZone)
        case .staleAbsolute(let effectiveDateUtc):
            return SerbianFormatter.formatAbsoluteShortDateTime(
                effectiveDateUtc, referenceDate: summary.generatedAtUtc,
                displayTimeZone: timeZone, locale: l10n.locale
            )
        }
    }

    private var feedSubLine: String? {
        guard let lastFeed = summary.lastFeed else { return nil }
        let clockText = SerbianFormatter.formatClock24(lastFeed.effectiveDateUtc, in: timeZone)
        let detail = feedMethodDetail(for: lastFeed)
        return detail.map { "\($0) · \(clockText)" } ?? clockText
    }

    /// Night Calm sub-line: method detail only, since the hero already shows the clock time.
    private var feedSubLineDetail: String? {
        summary.lastFeed.flatMap { feedMethodDetail(for: $0) }
    }

    private func feedMethodDetail(for lastFeed: HomeLastFeedSummary) -> String? {
        switch lastFeed.method {
        case .bottle:
            guard let volumeMl = lastFeed.volumeMl else { return l10n.homeDanasBottleLabel }
            return
                "\(l10n.homeDanasBottleLabel), \(SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale))"
        case .breast:
            guard let side = lastFeed.breastSide else { return l10n.homeHeroBreastLabel }
            return "\(l10n.homeHeroBreastLabel), \(l10n.sideName(side))"
        case nil:
            if let volumeMl = lastFeed.volumeMl {
                return SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale)
            }
            return summary.lastRecordedBreastSide.map { "\(l10n.feedLastSideMemory) \(l10n.sideName($0))" }
        }
    }
}

/// The digits on the open scene are larger than any text style and still grow with the text size. The accessibility
/// sizes, and texts with no `size`, keep their style.
struct HomeSceneDigits: ViewModifier {
    @ScaledMetric private var points: CGFloat
    private let isLarge: Bool
    private let style: Font.TextStyle
    private let weight: Font.Weight
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    init(size: CGFloat?, style: Font.TextStyle, weight: Font.Weight = .bold) {
        _points = ScaledMetric(wrappedValue: size ?? 0, relativeTo: .largeTitle)
        isLarge = size != nil
        self.style = style
        self.weight = weight
    }

    func body(content: Content) -> some View {
        if !isLarge || dynamicTypeSize.isAccessibilitySize {
            content.heroNumber(style, weight: weight)
        } else {
            content.font(.system(size: points, weight: weight, design: .rounded).monospacedDigit())
                .lineLimit(1).minimumScaleFactor(0.6)
        }
    }
}

private struct HomeHeroReadoutState: Equatable {
    let heroValue: String
    let anchorText: String?
    let subLine: String?
}

/// Butter morning summary speech bubble (`07:00–11:00` Day-only, hidden while timers run, Spec §6.1).
struct HomeMorningBubble: View {
    let summary: MorningSummary
    let locale: AppLocale
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 18, style: .continuous)
        let strokeOpacity = contrast == .increased ? 0.70 : 0.18
        let strokeWidth: CGFloat = contrast == .increased ? 1.0 : 0.5
        VStack(alignment: .leading, spacing: 0) {
            if dynamicTypeSize < .accessibility3 {
                // Points at the hedgehog, which stands centred above it on the open Home.
                BubblePointerTriangle().fill(palette.tintDelight)
                    .frame(width: 16, height: 8).frame(maxWidth: .infinity).accessibilityHidden(true)
            }
            Text(SerbianFormatter.formatMorningBubble(summary, locale: locale))
                .font(.subheadline).monospacedDigit().foregroundStyle(palette.tintDelightInk)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, NotebookSpacing.md).padding(.vertical, NotebookSpacing.sm)
                .background(shape.fill(palette.tintDelight))
                .overlay(shape.strokeBorder(palette.tintDelightInk.opacity(strokeOpacity), lineWidth: strokeWidth))
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("home.morningBubble")
    }
}

private struct BubblePointerTriangle: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.midX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.closeSubpath()
        return path
    }
}
