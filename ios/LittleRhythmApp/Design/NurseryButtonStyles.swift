import LittleRhythmCore
import SwiftUI

/// Tactile pressable button style driven by the ADR-024 `press` token
/// (`scale 0.96` with `spring(duration: 0.22, bounce: 0)`; `opacity 0.85` under Reduce Motion).
public struct PressableButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { ButtonBody(configuration: configuration) }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration
        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            configuration.label
                .scaleEffect(configuration.isPressed ? resolved.scaleOnPress : 1.0)
                .opacity(configuration.isPressed ? resolved.opacityOnPress : 1.0)
                .animation(resolved.animation, value: configuration.isPressed)
                .contentShape(Rectangle())
        }
    }
}

/// >= 52pt full-width filled primary action row style with AX5 Dynamic Type wrapping.
public struct NurseryPrimaryButtonStyle: ButtonStyle {
    let backgroundColor: Color
    let foregroundColor: Color
    var minHeight: CGFloat = NotebookSpacing.actionRowMinHeight
    var borderColor: Color?
    var borderWidth: CGFloat = 1

    public init(
        backgroundColor: Color,
        foregroundColor: Color,
        minHeight: CGFloat = NotebookSpacing.actionRowMinHeight,
        borderColor: Color? = nil,
        borderWidth: CGFloat = 1
    ) {
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.minHeight = minHeight
        self.borderColor = borderColor
        self.borderWidth = borderWidth
    }

    /// Primary live-timer action style (`Sačuvaj podoj` / `Završi san`): during Night Calm
    /// (`21:00–07:00`) a dusty category tint fill + category ink + `0.5 pt` rim (sand on
    /// `#2A2420` for feed, lavender on `#24222E` for sleep, both `>= 4.5:1`, ADR-031);
    /// solid category accent fill + `onAccentText` otherwise (`CALM-UX-003` REQ-5).
    public static func liveTimerAction(
        palette: NurseryPalette,
        kind: EventKind,
        isTonal: Bool,
        minHeight: CGFloat = 48
    ) -> NurseryPrimaryButtonStyle {
        if isTonal {
            let ink = palette.tintInk(for: kind)
            return NurseryPrimaryButtonStyle(
                backgroundColor: palette.tint(for: kind),
                foregroundColor: ink,
                minHeight: minHeight,
                borderColor: ink.opacity(0.28),
                borderWidth: 0.5
            )
        }
        return NurseryPrimaryButtonStyle(
            backgroundColor: palette.accent(for: kind),
            foregroundColor: palette.onAccentText,
            minHeight: minHeight
        )
    }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(
            configuration: configuration,
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            minHeight: minHeight,
            borderColor: borderColor,
            borderWidth: borderWidth
        )
    }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration
        let backgroundColor: Color
        let foregroundColor: Color
        let minHeight: CGFloat
        let borderColor: Color?
        let borderWidth: CGFloat

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
            configuration.label
                .font(.headline.weight(.semibold))
                .foregroundStyle(foregroundColor)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .background(shape.fill(backgroundColor))
                .overlay(
                    shape.strokeBorder(borderColor ?? Color.clear, lineWidth: borderColor == nil ? 0 : borderWidth)
                )
                .scaleEffect(configuration.isPressed ? resolved.scaleOnPress : 1.0)
                .opacity(configuration.isPressed ? resolved.opacityOnPress : 1.0)
                .animation(resolved.animation, value: configuration.isPressed)
                .contentShape(shape)
        }
    }
}

/// >= 52pt full-width outlined secondary action row style with AX5 Dynamic Type wrapping.
public struct NotebookSecondaryActionRowStyle: ButtonStyle {
    let palette: NurseryPalette
    var minHeight: CGFloat = NotebookSpacing.actionRowMinHeight
    var foregroundColor: Color?
    var borderColor: Color?

    public init(
        palette: NurseryPalette,
        minHeight: CGFloat = NotebookSpacing.actionRowMinHeight,
        foregroundColor: Color? = nil,
        borderColor: Color? = nil
    ) {
        self.palette = palette
        self.minHeight = minHeight
        self.foregroundColor = foregroundColor
        self.borderColor = borderColor
    }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(
            configuration: configuration,
            palette: palette,
            minHeight: minHeight,
            foregroundColor: foregroundColor,
            borderColor: borderColor
        )
    }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration
        let palette: NurseryPalette
        let minHeight: CGFloat
        let foregroundColor: Color?
        let borderColor: Color?

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
            configuration.label
                .font(.headline.weight(.semibold))
                .foregroundStyle(foregroundColor ?? palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
                .background(
                    shape.fill(configuration.isPressed ? palette.elevatedSurface : palette.surface)
                )
                .overlay(
                    shape.stroke(borderColor ?? palette.border, lineWidth: 1)
                )
                .scaleEffect(configuration.isPressed ? resolved.scaleOnPress : 1.0)
                .opacity(configuration.isPressed ? resolved.opacityOnPress : 1.0)
                .animation(resolved.animation, value: configuration.isPressed)
                .contentShape(shape)
        }
    }
}

/// >= 44pt selection chip style for 3 a.m. one-handed tapping and AX5 reflow.
public struct NurseryChipButtonStyle: ButtonStyle {
    let palette: NurseryPalette
    let isSelected: Bool
    let accent: Color

    public init(palette: NurseryPalette, isSelected: Bool, accent: Color) {
        self.palette = palette
        self.isSelected = isSelected
        self.accent = accent
    }

    public func makeBody(configuration: Configuration) -> some View {
        ChipBody(configuration: configuration, palette: palette, isSelected: isSelected, accent: accent)
    }

    private struct ChipBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @Environment(\.motionClock) private var clock
        let configuration: Configuration
        let palette: NurseryPalette
        let isSelected: Bool
        let accent: Color

        var body: some View {
            let resolved = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
            let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
            configuration.label
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? palette.onAccentText : palette.primaryText)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .background(
                    shape.fill(isSelected ? accent : palette.elevatedSurface)
                )
                .overlay(
                    shape.stroke(isSelected ? accent : palette.border, lineWidth: 1)
                )
                .scaleEffect(configuration.isPressed ? resolved.scaleOnPress : 1.0)
                .opacity(configuration.isPressed ? resolved.opacityOnPress : 1.0)
                .animation(resolved.animation, value: configuration.isPressed)
                .contentShape(shape)
        }
    }
}
