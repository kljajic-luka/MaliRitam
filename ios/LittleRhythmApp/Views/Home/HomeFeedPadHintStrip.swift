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
            Image(systemName: "arrow.up")
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(l10n.homeFeedPadHint)
                .font(.footnote)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            if let onDismiss {
                Button(action: onDismiss) {
                    Image(systemName: "xmark")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)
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
        .background(shape.fill(palette.elevatedSurface))
        .overlay(shape.stroke(palette.border, lineWidth: 1))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.feedPadHint")
    }
}

enum BedsideDeckMetrics {
    static let padCornerRadius: CGFloat = 16
    static let primaryPadMinHeight: CGFloat = 72
    static let secondaryPadMinHeight: CGFloat = 70
    static let nightSpecularOpacity: Double = 0.08
    static let nightSpecularLineWidth: CGFloat = 0.5
}

struct BedsidePadSurfaceModifier: ViewModifier {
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

struct BedsidePadButtonStyle: ButtonStyle {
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
    func bedsidePadSurface(background: Color, borderColor: Color, palette: NurseryPalette) -> some View {
        modifier(BedsidePadSurfaceModifier(background: background, borderColor: borderColor, palette: palette))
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
