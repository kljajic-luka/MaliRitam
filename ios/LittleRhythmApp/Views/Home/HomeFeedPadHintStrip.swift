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
                .calmCaption(weight: .semibold)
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
                        .calmCaption(weight: .semibold)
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
    /// Bedside pad height (`FD #30` D9, `ADR-042`); was 64 pt in Build #1.
    static let padMinHeight: CGFloat = 76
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

/// Bedside pad press: `0.97` compression only. No press-in tick (Night polish, `FD #25`): one action = one haptic,
/// so the save's `logCommit` (or the sheet it opens) is the only thing a caregiver feels.
struct BedsidePadButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        PadBody(configuration: configuration)
    }

    private struct PadBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            configuration.label
                .tactilePressEffect(isPressed: configuration.isPressed, resolved: resolved)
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
