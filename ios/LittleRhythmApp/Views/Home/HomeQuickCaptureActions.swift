import LittleRhythmCore
import SwiftUI

/// Tactile 3-Pad Bedside Instrument Deck (ADR-025): prominent full-width `Hranjenje` pad
/// above symmetrical 2-up `Pelena` | `Spavanje` pads (`68–72 pt`), automatic `ViewThatFits` /
/// `AX5` vertical reflow, Night `0.5 pt` top specular highlight, `80 ms` `0.97` press-in, and
/// daytime-only `.padPressIn` haptic.
struct HomeQuickCaptureActions: View {
    let hasActiveSleep: Bool
    var hasActiveFeed: Bool = false
    var suggestedNextBreastSide: BreastSide?
    let l10n: L10n
    let palette: NurseryPalette
    let onOpenCapture: (CaptureSheetKind) -> Void
    var onStartFeedTimer: (() -> Void)?
    var onStartSleepTimer: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let feedTimerTitle = l10n.homeStartNursingTimerMenuAction(side: suggestedNextBreastSide ?? .left)
        VStack(spacing: NotebookSpacing.sm) {
            Button {
                onOpenCapture(.feed)
            } label: {
                HomePrimaryFeedPad(title: l10n.actionFeed, subtitle: l10n.feedModeQuick, palette: palette)
            }
            .buttonStyle(BedsidePadButtonStyle())
            .holdForTimerAction(
                isEnabled: !hasActiveFeed, title: feedTimerTitle, symbol: "timer", action: onStartFeedTimer
            )
            .accessibilityIdentifier("home.action.feed")

            if dynamicTypeSize.isAccessibilitySize {
                stackedSecondaryPads
            } else {
                ViewThatFits(in: .horizontal) {
                    EqualWidthTwoUpLayout(spacing: NotebookSpacing.sm) {
                        diaperPadButton(compactTwoUp: true)
                        sleepPadButton(compactTwoUp: true)
                    }
                    stackedSecondaryPads
                }
            }
        }
    }

    private var stackedSecondaryPads: some View {
        VStack(spacing: NotebookSpacing.sm) {
            diaperPadButton(compactTwoUp: false)
            sleepPadButton(compactTwoUp: false)
        }
    }

    private func diaperPadButton(compactTwoUp: Bool) -> some View {
        Button {
            onOpenCapture(.diaper)
        } label: {
            HomeSecondaryInstrumentPad(
                icon: "leaf.fill", title: l10n.actionDiaper, subtitle: nil,
                background: palette.tintDiaper, ink: palette.tintDiaperInk,
                palette: palette, compactTwoUp: compactTwoUp
            )
        }
        .buttonStyle(BedsidePadButtonStyle())
        .accessibilityIdentifier("home.action.diaper")
    }

    private func sleepPadButton(compactTwoUp: Bool) -> some View {
        Button {
            onOpenCapture(hasActiveSleep ? .editActiveSleep : .sleep)
        } label: {
            HomeSecondaryInstrumentPad(
                icon: "moon.zzz.fill", title: l10n.actionSleep,
                subtitle: hasActiveSleep ? l10n.sleepAdjustStartAction : l10n.sleepModeTimer,
                background: palette.tintSleep, ink: palette.tintSleepInk,
                palette: palette, compactTwoUp: compactTwoUp
            )
        }
        .buttonStyle(BedsidePadButtonStyle())
        .holdForTimerAction(
            isEnabled: !hasActiveSleep, title: l10n.homeStartSleepTimerMenuAction,
            symbol: "moon.stars.fill", action: onStartSleepTimer
        )
        .accessibilityIdentifier("home.action.sleep")
    }
}

private enum BedsideDeckMetrics {
    static let padCornerRadius: CGFloat = 16
    static let primaryPadMinHeight: CGFloat = 72
    static let secondaryPadMinHeight: CGFloat = 70
    static let nightSpecularOpacity: Double = 0.08
    static let nightSpecularLineWidth: CGFloat = 0.5
}

/// Guarantees strict 50/50 cell widths and equal row height in 2-up mode while reporting
/// `2 * maxIdealWidth + spacing` during `ViewThatFits` horizontal probing.
private struct EqualWidthTwoUpLayout: Layout {
    let spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let count = CGFloat(subviews.count)
        let totalSpacing = spacing * max(0, count - 1)
        if let width = proposal.width, width.isFinite {
            let cellWidth = max(0, (width - totalSpacing) / count)
            let cellProposal = ProposedViewSize(width: cellWidth, height: nil)
            let rowHeight = subviews.map { $0.sizeThatFits(cellProposal).height }.max() ?? 0
            return CGSize(width: width, height: rowHeight)
        }
        let ideals = subviews.map { $0.sizeThatFits(.unspecified) }
        let maxWidth = ideals.map(\.width).max() ?? 0
        let maxHeight = ideals.map(\.height).max() ?? 0
        return CGSize(width: maxWidth * count + totalSpacing, height: maxHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard !subviews.isEmpty else { return }
        let count = CGFloat(subviews.count)
        let totalSpacing = spacing * max(0, count - 1)
        let cellWidth = max(0, (bounds.width - totalSpacing) / count)
        let cellProposal = ProposedViewSize(width: cellWidth, height: bounds.height)
        for (index, subview) in subviews.enumerated() {
            let originX = bounds.minX + CGFloat(index) * (cellWidth + spacing)
            subview.place(at: CGPoint(x: originX, y: bounds.minY), anchor: .topLeading, proposal: cellProposal)
        }
    }
}

private struct HomePadIconBadge: View {
    let icon: String
    let ink: Color
    let palette: NurseryPalette
    let size: CGFloat
    let font: Font
    let chipOpacity: Double

    var body: some View {
        ZStack {
            Circle().fill(palette.surface.opacity(chipOpacity))
            Image(systemName: icon)
                .font(font).symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(ink).accessibilityHidden(true)
        }
        .frame(width: size, height: size)
    }
}

private struct HomePrimaryFeedPad: View {
    let title: String
    let subtitle: String
    let palette: NurseryPalette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let titleView = Text(title).titleRounded(.title3, weight: .semibold).foregroundStyle(palette.primaryText)
            .fixedSize(horizontal: false, vertical: true)
        let subtitleView = Text(subtitle).font(.subheadline).foregroundStyle(palette.tintFeedInk)
            .fixedSize(horizontal: false, vertical: true)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    HStack(spacing: NotebookSpacing.sm) {
                        iconBadge
                        titleView
                    }
                    subtitleView
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    iconBadge
                    VStack(alignment: .leading, spacing: 2) {
                        titleView
                        subtitleView
                    }
                    Spacer(minLength: NotebookSpacing.xs)
                    Image(systemName: "plus")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.tintFeedInk)
                        .accessibilityHidden(true)
                }
            }
        }
        .padding(.horizontal, NotebookSpacing.md).padding(.vertical, NotebookSpacing.sm)
        .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.primaryPadMinHeight, alignment: .leading)
        .bedsidePadSurface(
            background: palette.tintFeed,
            borderColor: palette.tintFeedInk.opacity(palette.resolvedTheme == .night ? 0.32 : 0.28),
            palette: palette
        )
    }

    private var iconBadge: some View {
        HomePadIconBadge(
            icon: "drop.fill", ink: palette.tintFeedInk, palette: palette,
            size: dynamicTypeSize.isAccessibilitySize ? 44 : 40,
            font: .body.weight(.semibold), chipOpacity: palette.resolvedTheme == .night ? 0.45 : 0.88
        )
    }
}

private struct HomeSecondaryInstrumentPad: View {
    let icon: String
    let title: String
    let subtitle: String?
    let background: Color
    let ink: Color
    let palette: NurseryPalette
    let compactTwoUp: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if compactTwoUp {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    HStack(spacing: NotebookSpacing.xs) {
                        iconBadge
                        titleText
                    }
                    subtitleText
                }
                .padding(.horizontal, NotebookSpacing.sm).padding(.vertical, 10)
                .frame(
                    maxWidth: .infinity, minHeight: BedsideDeckMetrics.secondaryPadMinHeight,
                    maxHeight: .infinity, alignment: .leading
                )
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    iconBadge
                    VStack(alignment: .leading, spacing: 2) {
                        titleText
                        subtitleText
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, NotebookSpacing.md).padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.secondaryPadMinHeight, alignment: .leading)
            }
        }
        .bedsidePadSurface(
            background: background,
            borderColor: palette.border.opacity(palette.resolvedTheme == .night ? 0.55 : 0.78),
            palette: palette
        )
    }

    private var iconBadge: some View {
        let size: CGFloat = compactTwoUp ? 28 : (dynamicTypeSize.isAccessibilitySize ? 40 : 32)
        return HomePadIconBadge(
            icon: icon, ink: ink, palette: palette, size: size,
            font: .subheadline.weight(.semibold), chipOpacity: palette.resolvedTheme == .night ? 0.42 : 0.80
        )
    }

    private var titleText: some View {
        Text(title).titleRounded(.headline, weight: .semibold).foregroundStyle(palette.primaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder private var subtitleText: some View {
        if let subtitle {
            Text(subtitle).font(.footnote).foregroundStyle(ink).fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct BedsidePadSurfaceModifier: ViewModifier {
    let background: Color
    let borderColor: Color
    let palette: NurseryPalette
    @Environment(\.displayScale) private var displayScale

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: BedsideDeckMetrics.padCornerRadius, style: .continuous)
        let hairline = 1.0 / max(displayScale, 1.0)
        content
            .background(shape.fill(background))
            .overlay(shape.strokeBorder(borderColor, lineWidth: hairline))
            .overlay {
                if palette.resolvedTheme == .night {
                    shape.inset(by: hairline)
                        .strokeBorder(
                            Color.white.opacity(BedsideDeckMetrics.nightSpecularOpacity),
                            lineWidth: BedsideDeckMetrics.nightSpecularLineWidth
                        )
                        .mask(alignment: .top) { Rectangle().frame(height: BedsideDeckMetrics.padCornerRadius) }
                }
            }
            .contentShape(shape)
    }
}

private struct BedsidePadButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { PadBody(configuration: configuration) }

    private struct PadBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        @State private var pressInTrigger = 0
        let configuration: Configuration

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            configuration.label
                .scaleEffect(configuration.isPressed ? resolved.scaleOnPress : 1.0)
                .opacity(configuration.isPressed ? resolved.opacityOnPress : 1.0)
                .animation(resolved.animation, value: configuration.isPressed)
                .onChange(of: configuration.isPressed) { wasPressed, isPressed in
                    if !wasPressed && isPressed { pressInTrigger += 1 }
                }
                .haptic(.padPressIn, trigger: pressInTrigger)
        }
    }
}

extension View {
    fileprivate func bedsidePadSurface(background: Color, borderColor: Color, palette: NurseryPalette) -> some View {
        modifier(BedsidePadSurfaceModifier(background: background, borderColor: borderColor, palette: palette))
    }

    @ViewBuilder
    fileprivate func holdForTimerAction(isEnabled: Bool, title: String, symbol: String, action: (() -> Void)?)
        -> some View
    {
        if isEnabled, let action {
            self.contextMenu { Button(action: action) { Label(title, systemImage: symbol) } }
                .accessibilityAction(named: Text(title)) { action() }
        } else {
            self
        }
    }
}
