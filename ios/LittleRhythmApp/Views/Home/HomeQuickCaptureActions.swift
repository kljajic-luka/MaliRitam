import LittleRhythmCore
import SwiftUI

/// Build #1 pinned thumb-zone 3-pad log deck (`ADR-034`, Spec §6.1), one-tap since `ADR-042` (bedside spec §2, §6):
/// 76 pt pads (`FD #30` D9) sharing one height, the feeding pad about 1.58 times as wide as the other two
/// (`FD #32`, `ADR-043`), icon above label, 8 pt gaps, 3 pt Day key edge / Night tinted rim,
/// `"Završi san"` / `"Završi podoj"` while a timer runs, the usual bottle amount under Hranjenje when one tap
/// saves it, hold 0.5 s or `Sve opcije` for the full sheet, Voice Control `.accessibilityInputLabels`, AX stack.
/// A small chevron and a VoiceOver hint mark the pads whose tap opens choices instead of acting (`FD #32` Q6).
struct HomeQuickCaptureActions: View {
    let hasActiveSleep: Bool
    var hasActiveFeed: Bool = false
    /// Shown under Hranjenje only when one tap saves the usual bottle (formula mode).
    var formulaBottleCaption: String?
    /// The pad whose tray is open keeps its pressed look.
    var openPad: BedsidePad?
    /// The pad whose entry was just saved shows a soft check for a second (spec §4).
    var checkedPad: BedsidePad?
    var showFeedPadHint: Bool = false
    let l10n: L10n
    let palette: NurseryPalette
    let onTapPad: (BedsidePad) -> Void
    let onHoldPad: (BedsidePad) -> Void
    let onAllOptions: (BedsidePad) -> Void
    var onDismissFeedPadHint: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.motionClock) private var clock
    @AccessibilityFocusState private var focusedPad: BedsidePad?

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let selectMotion = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
        VStack(spacing: 0) {
            NotebookHairlineDivider(palette: palette)
            VStack(spacing: NotebookSpacing.xs) {
                if showFeedPadHint {
                    HomeFeedPadHintStrip(l10n: l10n, palette: palette, onDismiss: onDismissFeedPadHint)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
                }
                if stacked {
                    VStack(spacing: NotebookSpacing.xs) { pads(stacked: true) }
                } else {
                    BedsidePadRow(spacing: NotebookSpacing.xs) { pads(stacked: false) }
                }
            }
            .animation(selectMotion.animation, value: showFeedPadHint)
            .animation(selectMotion.animation, value: openPad)
            .animation(selectMotion.animation, value: checkedPad)
            .animation(selectMotion.animation, value: hasActiveFeed)
            .animation(selectMotion.animation, value: hasActiveSleep)
            .padding(.horizontal, NotebookSpacing.screenInset).padding(.vertical, NotebookSpacing.xs)
        }
        .background(palette.background)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: HomePinnedDockHeightKey.self, value: proxy.size.height)
            }
        }
        .onChange(of: openPad) { previous, next in
            if next == nil, let previous { focusedPad = previous }
        }
    }

    @ViewBuilder
    private func pads(stacked: Bool) -> some View {
        pad(
            .feed,
            face: PadFace(
                kind: .feed, icon: hasActiveFeed ? "drop.halffull" : "drop.fill",
                title: hasActiveFeed ? l10n.homeNursingPadStopAction : l10n.actionFeed,
                caption: hasActiveFeed ? nil : formulaBottleCaption,
                inputs: hasActiveFeed ? l10n.homePadStopNursingInputLabels : l10n.homePadFeedInputLabels,
                opensChoices: !hasActiveFeed && formulaBottleCaption == nil),
            stacked: stacked
        )
        pad(
            .diaper,
            face: PadFace(
                kind: .diaper, icon: "leaf.fill", title: l10n.actionDiaper, caption: nil,
                inputs: l10n.homePadDiaperInputLabels, opensChoices: true),
            stacked: stacked
        )
        pad(
            .sleep,
            face: PadFace(
                kind: .sleep, icon: hasActiveSleep ? "moon.stars.fill" : "moon.zzz.fill",
                title: hasActiveSleep ? l10n.homeSleepPadStopAction : l10n.actionSleep, caption: nil,
                inputs: hasActiveSleep ? l10n.homePadStopSleepInputLabels : l10n.homePadSleepInputLabels),
            stacked: stacked
        )
    }

    private func pad(_ pad: BedsidePad, face: PadFace, stacked: Bool) -> some View {
        let tokens = palette.padTokens(for: face.kind, increasedContrast: contrast == .increased)
        let press = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
        let isOpen = openPad == pad
        return Button {
            onTapPad(pad)
        } label: {
            HomeLogPadLabel(
                icon: face.icon, title: face.title, caption: face.caption, tokens: tokens, palette: palette,
                stacked: stacked, opensChoices: face.opensChoices, isOpen: isOpen, isChecked: checkedPad == pad
            )
            .scaleEffect(isOpen ? press.scaleOnPress : 1).opacity(isOpen ? press.opacityOnPress : 1)
        }
        .buttonStyle(BedsidePadButtonStyle())
        .simultaneousGesture(LongPressGesture(minimumDuration: 0.5).onEnded { _ in onHoldPad(pad) })
        .accessibilityLabel(face.title)
        .accessibilityValue(face.caption ?? "")
        .accessibilityHint(face.opensChoices && !isOpen ? l10n.homePadOpensChoicesHint : "")
        .accessibilityInputLabels(face.inputs)
        .accessibilityAction(named: Text(l10n.homePadAllOptionsAction)) { onAllOptions(pad) }
        .accessibilityFocused($focusedPad, equals: pad)
        .accessibilityIdentifier("home.action.\(pad.rawValue)")
    }

    /// What one pad shows and says; `kind` picks its tint.
    private struct PadFace {
        let kind: EventKind
        let icon: String
        let title: String
        let caption: String?
        let inputs: [String]
        /// The tap opens the tray (or the full sheet at the largest text) and saves nothing yet.
        var opensChoices = false
    }
}

private struct HomeLogPadLabel: View {
    let icon: String
    let title: String
    let caption: String?
    let tokens: NurseryPadTokens
    let palette: NurseryPalette
    let stacked: Bool
    let opensChoices: Bool
    let isOpen: Bool
    let isChecked: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if stacked {
                HStack(spacing: NotebookSpacing.sm) {
                    iconView
                    VStack(alignment: .leading, spacing: 2) {
                        Text(title).titleRounded(.headline, weight: .bold).foregroundStyle(tokens.ink)
                            .fixedSize(horizontal: false, vertical: true)
                        captionView
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, NotebookSpacing.md).padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.padMinHeight, alignment: .leading)
            } else {
                VStack(spacing: caption == nil ? NotebookSpacing.xxs : 2) {
                    iconView
                    // From xLarge a narrow pad cannot hold `Završi san` on one line even at the 0.75 floor, so a
                    // two-word label may take a second line there instead of being cut (the pads grow together).
                    // A single word keeps one line and scales, so it is never hyphenated.
                    Text(title).titleRounded(.subheadline, weight: .bold).foregroundStyle(tokens.ink)
                        .multilineTextAlignment(.center)
                        .lineLimit(dynamicTypeSize >= .xLarge && title.contains(" ") ? 2 : 1)
                        .minimumScaleFactor(0.75)
                    captionView
                }
                .padding(.horizontal, NotebookSpacing.xs)
                .padding(.vertical, caption == nil ? NotebookSpacing.xs : NotebookSpacing.xxs)
                .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.padMinHeight, maxHeight: .infinity)
            }
        }
        .overlay(alignment: stacked ? .trailing : .topTrailing) {
            if opensChoices {
                HomePadChoicesMark(
                    isOpen: isOpen, stacked: stacked, turns: !reduceMotion && palette.resolvedTheme == .day,
                    ink: tokens.ink)
            }
        }
        .bedsidePadSurface(tokens: tokens, palette: palette)
        .overlay {
            if isOpen {
                RoundedRectangle(cornerRadius: BedsideDeckMetrics.padCornerRadius, style: .continuous)
                    .strokeBorder(tokens.ink.opacity(0.55), lineWidth: 1.5)
            }
        }
    }

    @ViewBuilder
    private var captionView: some View {
        if let caption {
            Text(caption).calmCaption(.caption, weight: .semibold).monospacedDigit().foregroundStyle(tokens.ink)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
    }

    /// The check lies over the icon, so the label never moves.
    private var iconView: some View {
        glyph(icon).opacity(isChecked ? 0 : 1).overlay {
            if isChecked {
                glyph("checkmark").transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.84)))
            }
        }
    }

    private func glyph(_ name: String) -> some View {
        Image(systemName: name).font(.title3.weight(.semibold)).symbolRenderingMode(.hierarchical)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(tokens.ink).accessibilityHidden(true)
    }
}

/// The chevron on a pad that opens choices (`FD #32` Q6). It lies over the pad's free corner (stacked: the free end),
/// so the label never moves or shrinks, and in the corner it stops growing before it reaches the icon.
/// It turns down while the tray is open, at once at night and under Reduce Motion.
private struct HomePadChoicesMark: View {
    let isOpen: Bool
    let stacked: Bool
    let turns: Bool
    let ink: Color

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        Image(systemName: "chevron.up").font((stacked ? Font.body : .caption2).weight(.bold))
            .dynamicTypeSize(...(stacked ? DynamicTypeSize.xxxLarge : .xLarge))
            .foregroundStyle(ink.opacity(contrast == .increased ? 1 : 0.8))
            .rotationEffect(.degrees(isOpen ? 180 : 0))
            .transaction { if !turns { $0.animation = nil } }
            .padding(stacked ? .trailing : [.top, .trailing], stacked ? NotebookSpacing.sm : 10)
            .accessibilityHidden(true)
    }
}

/// One row of pads sharing one height, the first (feeding) pad `leadingWeight` times as wide as each of the
/// others (`FD #32`, `ADR-043`: about 1.58 : 1 : 1 in every feeding mode, by day and at night).
struct BedsidePadRow: Layout {
    static let leadingWeight: CGFloat = 1.58
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let width = proposal.width ?? idealWidth(subviews)
        let heights = zip(subviews, widths(total: width, count: subviews.count)).map { subview, padWidth in
            subview.sizeThatFits(ProposedViewSize(width: padWidth, height: nil)).height
        }
        return CGSize(width: width, height: heights.max() ?? 0)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        var leading = bounds.minX
        for (subview, padWidth) in zip(subviews, widths(total: bounds.width, count: subviews.count)) {
            subview.place(
                at: CGPoint(x: leading, y: bounds.minY), anchor: .topLeading,
                proposal: ProposedViewSize(width: padWidth, height: bounds.height))
            leading += padWidth + spacing
        }
    }

    private func widths(total: CGFloat, count: Int) -> [CGFloat] {
        guard count > 0 else { return [] }
        let weights = (0..<count).map { $0 == 0 ? Self.leadingWeight : 1 }
        let unit = max(0, total - spacing * CGFloat(count - 1)) / weights.reduce(0, +)
        return weights.map { $0 * unit }
    }

    private func idealWidth(_ subviews: Subviews) -> CGFloat {
        subviews.map { $0.sizeThatFits(.unspecified).width }.reduce(0, +)
            + spacing * CGFloat(max(0, subviews.count - 1))
    }
}
