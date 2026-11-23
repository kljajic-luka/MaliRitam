import SwiftUI

/// >= 52pt full-width filled primary action row style with AX5 Dynamic Type wrapping.
public struct NurseryPrimaryButtonStyle: ButtonStyle {
    let backgroundColor: Color
    let foregroundColor: Color
    var minHeight: CGFloat = NotebookSpacing.actionRowMinHeight
    var borderColor: Color?

    public init(
        backgroundColor: Color,
        foregroundColor: Color,
        minHeight: CGFloat = NotebookSpacing.actionRowMinHeight,
        borderColor: Color? = nil
    ) {
        self.backgroundColor = backgroundColor
        self.foregroundColor = foregroundColor
        self.minHeight = minHeight
        self.borderColor = borderColor
    }

    public func makeBody(configuration: Configuration) -> some View {
        ButtonBody(
            configuration: configuration,
            backgroundColor: backgroundColor,
            foregroundColor: foregroundColor,
            minHeight: minHeight,
            borderColor: borderColor
        )
    }

    private struct ButtonBody: View {
        @Environment(\.accessibilityReduceMotion) private var reduceMotion
        @ScaledMetric(relativeTo: .headline) private var verticalPadding: CGFloat = NotebookSpacing.sm
        let configuration: Configuration
        let backgroundColor: Color
        let foregroundColor: Color
        let minHeight: CGFloat
        let borderColor: Color?

        var body: some View {
            let cornerRadius = NotebookSpacing.controlCornerRadius
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            configuration.label
                .font(.headline.weight(.semibold))
                .foregroundStyle(foregroundColor)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, verticalPadding)
                .frame(maxWidth: .infinity, minHeight: minHeight)
                .background(
                    shape.fill(backgroundColor.opacity(configuration.isPressed ? 0.86 : 1.0))
                )
                .overlay(
                    shape.stroke(borderColor ?? Color.clear, lineWidth: borderColor == nil ? 0 : 1)
                )
                .scaleEffect(!reduceMotion && configuration.isPressed ? 0.985 : 1.0)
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
        @ScaledMetric(relativeTo: .headline) private var verticalPadding: CGFloat = NotebookSpacing.sm
        let configuration: Configuration
        let palette: NurseryPalette
        let minHeight: CGFloat
        let foregroundColor: Color?
        let borderColor: Color?

        var body: some View {
            let cornerRadius = NotebookSpacing.controlCornerRadius
            let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
            configuration.label
                .font(.headline.weight(.semibold))
                .foregroundStyle(foregroundColor ?? palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, verticalPadding)
                .frame(maxWidth: .infinity, minHeight: minHeight, alignment: .leading)
                .background(
                    shape.fill(configuration.isPressed ? palette.elevatedSurface : palette.surface)
                )
                .overlay(
                    shape.stroke(borderColor ?? palette.border, lineWidth: 1)
                )
                .scaleEffect(!reduceMotion && configuration.isPressed ? 0.985 : 1.0)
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
        ChipBody(
            configuration: configuration,
            palette: palette,
            isSelected: isSelected,
            accent: accent
        )
    }

    private struct ChipBody: View {
        @ScaledMetric(relativeTo: .subheadline) private var verticalPadding: CGFloat = NotebookSpacing.xs
        let configuration: Configuration
        let palette: NurseryPalette
        let isSelected: Bool
        let accent: Color

        var body: some View {
            let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
            configuration.label
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? palette.onAccentText : palette.primaryText)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, verticalPadding)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .background(
                    shape.fill(isSelected ? accent : palette.elevatedSurface)
                )
                .overlay(
                    shape.stroke(isSelected ? accent : palette.border, lineWidth: 1)
                )
                .opacity(configuration.isPressed ? 0.84 : 1.0)
                .contentShape(shape)
        }
    }
}
