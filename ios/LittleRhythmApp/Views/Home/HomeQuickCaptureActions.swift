import LittleRhythmCore
import SwiftUI

/// Three full-width Calm Premium (ADR-024) category-tinted quick-capture rows (`>= 52 pt`,
/// AX5-safe, `PressableButtonStyle`, hierarchical SF Symbols, Hranjenje visually primary).
struct HomeQuickCaptureActions: View {
    let hasActiveSleep: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onOpenCapture: (CaptureSheetKind) -> Void

    var body: some View {
        VStack(spacing: NotebookSpacing.sm) {
            Button {
                onOpenCapture(.feed)
            } label: {
                HomeCaptureTileRow(
                    icon: "drop.fill", title: l10n.actionFeed, subtitle: l10n.feedModeQuick,
                    background: palette.tintFeed, ink: palette.tintFeedInk, isPrimary: true, palette: palette
                )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("home.action.feed")

            Button {
                onOpenCapture(.diaper)
            } label: {
                HomeCaptureTileRow(
                    icon: "leaf.fill", title: l10n.actionDiaper, subtitle: nil,
                    background: palette.tintDiaper, ink: palette.tintDiaperInk, isPrimary: false, palette: palette
                )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("home.action.diaper")

            Button {
                onOpenCapture(hasActiveSleep ? .editActiveSleep : .sleep)
            } label: {
                HomeCaptureTileRow(
                    icon: "moon.zzz.fill", title: l10n.actionSleep,
                    subtitle: hasActiveSleep ? l10n.sleepAdjustStartAction : l10n.sleepModeTimer,
                    background: palette.tintSleep, ink: palette.tintSleepInk, isPrimary: false, palette: palette
                )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("home.action.sleep")
        }
    }
}

private struct HomeCaptureTileRow: View {
    let icon: String
    let title: String
    let subtitle: String?
    let background: Color
    let ink: Color
    let isPrimary: Bool
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    HStack(spacing: NotebookSpacing.sm) {
                        iconBadge
                        titleText
                    }
                    subtitleText
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    iconBadge
                    titleText
                    Spacer(minLength: NotebookSpacing.xs)
                    subtitleText
                    if isPrimary {
                        Image(systemName: "plus")
                            .font(.subheadline.weight(.semibold)).foregroundStyle(ink).accessibilityHidden(true)
                    }
                }
            }
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, isPrimary ? NotebookSpacing.md : NotebookSpacing.sm)
        .frame(maxWidth: .infinity, minHeight: isPrimary ? 60 : NotebookSpacing.actionRowMinHeight, alignment: .leading)
        .background(shape.fill(background))
        .overlay(shape.stroke(isPrimary ? ink.opacity(0.45) : palette.border, lineWidth: isPrimary ? 1.5 : 1))
        .contentShape(shape)
    }

    private var iconBadge: some View {
        let size: CGFloat = dynamicTypeSize.isAccessibilitySize ? 44 : 36
        return ZStack {
            Circle().fill(isPrimary ? palette.surface : palette.surface.opacity(0.75))
            Image(systemName: icon)
                .font(.body.weight(.semibold)).symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(ink).accessibilityHidden(true)
        }
        .frame(width: size, height: size)
    }

    private var titleText: some View {
        Text(title)
            .font(isPrimary ? .titleRounded(.headline, weight: .semibold) : .headline.weight(.semibold))
            .foregroundStyle(palette.primaryText)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private var subtitleText: some View {
        if let subtitle {
            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(isPrimary ? ink : palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
