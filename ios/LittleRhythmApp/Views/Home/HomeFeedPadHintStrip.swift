import LittleRhythmCore
import SwiftUI

/// One-time calm Feed-pad hint shown on empty Home immediately after 2-step onboarding.
/// Auto-dismisses permanently upon tapping Feed, starting a feed timer, logging an entry, or tapping dismiss.
struct HomeFeedPadHintStrip: View {
    let l10n: L10n
    let palette: NurseryPalette
    let onDismiss: (() -> Void)?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        HStack(spacing: NotebookSpacing.xs) {
            Image(systemName: "arrow.down")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(l10n.homeFeedPadHint)
                .font(.footnote)
                .foregroundStyle(palette.tintDelightInk)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.tintDelightInk)
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(l10n.homeFeedPadHintDismiss)
                .accessibilityIdentifier("home.feedPadHint.dismiss")
            }
        }
        .padding(.leading, NotebookSpacing.sm)
        .padding(.trailing, NotebookSpacing.xxs)
        .padding(.vertical, NotebookSpacing.xxs)
        .background(shape.fill(palette.tintDelight))
        .overlay(shape.stroke(palette.tintDelightInk.opacity(0.22), lineWidth: 0.5))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.feedPadHint")
    }
}

enum BedsideDeckMetrics {
    static let padCornerRadius: CGFloat = NotebookSpacing.padCornerRadius
    static let padMinHeight: CGFloat = 64
    static let dayKeyEdgeHeight: CGFloat = 3
    static let nightSpecularOpacity: Double = 0.08
    static let nightSpecularLineWidth: CGFloat = 0.5
}

struct BedsidePadSurfaceModifier: ViewModifier {
    let tokens: NurseryPadTokens
    let palette: NurseryPalette

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.displayScale) private var displayScale

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: BedsideDeckMetrics.padCornerRadius, style: .continuous)
        let hairline = contrast == .increased ? 1.0 : (1.0 / max(displayScale, 1.0))

        if palette.resolvedTheme == .day {
            content
                .padding(.bottom, BedsideDeckMetrics.dayKeyEdgeHeight)
                .background {
                    ZStack(alignment: .top) {
                        shape.fill(tokens.edge)
                        shape.fill(tokens.fill)
                            .padding(.bottom, BedsideDeckMetrics.dayKeyEdgeHeight)
                    }
                }
                .overlay {
                    shape.strokeBorder(
                        tokens.edge.opacity(contrast == .increased ? 1.0 : 0.85),
                        lineWidth: hairline
                    )
                }
                .contentShape(shape)
        } else {
            let rimOpacity = contrast == .increased ? 0.85 : 0.34
            let rimWidth: CGFloat = contrast == .increased ? 1.0 : 0.75
            content
                .background(shape.fill(tokens.fill))
                .overlay(shape.strokeBorder(tokens.edge.opacity(rimOpacity), lineWidth: rimWidth))
                .overlay {
                    shape.inset(by: rimWidth)
                        .strokeBorder(
                            Color.white.opacity(BedsideDeckMetrics.nightSpecularOpacity),
                            lineWidth: BedsideDeckMetrics.nightSpecularLineWidth
                        )
                        .mask(alignment: .top) { Rectangle().frame(height: BedsideDeckMetrics.padCornerRadius) }
                }
                .contentShape(shape)
        }
    }
}

struct BedsidePadButtonStyle: ButtonStyle {
    var playsPressInHaptic: Bool = true

    func makeBody(configuration: Configuration) -> some View {
        PadBody(configuration: configuration, playsPressInHaptic: playsPressInHaptic)
    }

    private struct PadBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        @State private var pressInTrigger = 0
        let configuration: Configuration
        let playsPressInHaptic: Bool

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            configuration.label
                .tactilePressEffect(isPressed: configuration.isPressed, resolved: resolved)
                .onChange(of: configuration.isPressed) { wasPressed, isPressed in
                    if playsPressInHaptic && !wasPressed && isPressed { pressInTrigger += 1 }
                }
                .haptic(.padPressIn, trigger: pressInTrigger)
        }
    }
}

extension View {
    func bedsidePadSurface(tokens: NurseryPadTokens, palette: NurseryPalette) -> some View {
        modifier(BedsidePadSurfaceModifier(tokens: tokens, palette: palette))
    }

    @ViewBuilder
    func holdForTimerAction(isEnabled: Bool, title: String, symbol: String, action: (() -> Void)?)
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
