import LittleRhythmCore
import SwiftUI

/// Shared Home Hero hedgehog slot (`88–104 pt`, Spec §6.1 & §3) with ground shadow and tap purr (`hedgehogPurr`).
struct HeroHedgehogSlot: View {
    let state: MascotState
    let palette: NurseryPalette
    var size: CGFloat = 92
    var suppressContinuousMotion: Bool = false

    @Environment(\.hapticsEnabled) private var hapticsEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @State private var isPurrPulsing = false
    @State private var purrTask: Task<Void, Never>?

    private var groundShadowColor: Color {
        palette.resolvedTheme == .night ? Color(hex: 0x050706, alpha: 0.42) : Color(hex: 0x2D2433, alpha: 0.13)
    }

    var body: some View {
        Button(action: triggerPurr) {
            ZStack(alignment: .bottom) {
                Ellipse().fill(groundShadowColor).frame(width: size * 0.70, height: 10).blur(radius: 4).offset(y: 2)
                MascotView(
                    state: state, palette: palette, size: size, suppressContinuousMotion: suppressContinuousMotion
                )
                .scaleEffect(isPurrPulsing ? 1.04 : 1.0, anchor: .bottom)
            }
            .frame(width: size, height: size + 4).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)
        .onDisappear { purrTask?.cancel() }
    }

    private func triggerPurr() {
        NurseryHaptics.shared.playHedgehogPurr(enabled: hapticsEnabled, clock: clock)
        guard !reduceMotion && !MotionResolver.isNightCalm(clock: clock) else { return }
        purrTask?.cancel()
        withAnimation(.easeOut(duration: 0.12)) { isPurrPulsing = true }
        purrTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(160))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(duration: 0.22, bounce: 0.0)) { isPurrPulsing = false }
        }
    }
}

/// Build #1 Home idle Hero Card (`ADR-034`, Spec §6.1): radius 26 surface, `92 pt` hedgehog left (hidden at AX3+),
/// and `"Od hranjenja"` tabular hero readout right.
struct HomeHeroCard: View {
    let summary: HomeDanasSummary
    let volumeUnit: VolumeUnit
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette
    var isSettlingFirstLog: Bool = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    private var mascotState: MascotState {
        isSettlingFirstLog ? .resting : (palette.resolvedTheme == .night ? .sleeping : .idle)
    }

    var body: some View {
        let presentation = summary.feedHeroPresentation()
        let isStale = presentation.isStale
        let heroValue = feedHeroText(for: presentation)
        let subLine = feedSubLine

        HStack(alignment: .center, spacing: NotebookSpacing.md) {
            if dynamicTypeSize < .accessibility3 {
                HeroHedgehogSlot(
                    state: mascotState, palette: palette, size: 92, suppressContinuousMotion: isSettlingFirstLog
                )
            }
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(l10n.homeHeroSinceFeedLabel)
                    .font(.subheadline.weight(.medium)).foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    Text(heroValue)
                        .heroNumber(isStale ? .title2 : .largeTitle, weight: isStale ? .semibold : .bold)
                        .foregroundStyle(palette.primaryText).fixedSize(horizontal: false, vertical: true)
                        .contentTransition(allowsNumericTransition && !isStale ? .numericText() : .identity)
                        .motion(.number, value: heroValue)
                    if case .relative(_, let anchor?) = presentation {
                        Text(l10n.feedAnchorQualifier(anchor))
                            .font(.footnote).foregroundStyle(palette.secondaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                if let subLine {
                    Text(subLine)
                        .font(.subheadline).monospacedDigit().foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            .accessibilityLabel(
                subLine.map { "\(l10n.homeHeroSinceFeedLabel) · \(heroValue), \($0)" }
                    ?? "\(l10n.homeHeroSinceFeedLabel) · \(heroValue)"
            )
            .accessibilityAddTraits(.isHeader)
        }
        .padding(NotebookSpacing.md).frame(maxWidth: .infinity, alignment: .leading)
        .ritamCardSurface(palette: palette, cornerRadius: NotebookSpacing.heroCornerRadius)
        .accessibilityIdentifier("home.hero")
    }

    private func feedHeroText(for presentation: HomeFeedHeroPresentation) -> String {
        switch presentation {
        case .empty: return "—"
        case .relative(let elapsedSeconds, _): return l10n.homeDanasCompactDuration(seconds: elapsedSeconds)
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
            return summary.lastRecordedBreastSide.map { "\(l10n.homeHeroBreastLabel), \(l10n.sideName($0))" }
        }
    }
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
                BubblePointerTriangle().fill(palette.tintDelight)
                    .frame(width: 16, height: 8).padding(.leading, 46).accessibilityHidden(true)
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
