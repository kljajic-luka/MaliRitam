import LittleRhythmCore
import SwiftUI

/// Shared single-row tab header (`UX appeal Item 5`): screen title + optional subtitle chip on the left,
/// circular moon/sun theme toggle and unified utility menu (`Za smenu` inside `"⋯"`) on the right.
struct RitamTabHeader: View {
    let title: String
    var subtitleChip: String?
    let l10n: L10n
    let palette: NurseryPalette
    let onToggleTheme: () -> Void
    let onOpenUtility: (UtilitySheetKind) -> Void
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let isNight = palette.resolvedTheme == .night
        let toggleLabel = isNight ? l10n.homeThemeSwitchToDayAction : l10n.homeThemeSwitchToNightAction
        let buttonBorderColor =
            contrast == .increased
            ? palette.primaryText.opacity(
                isNight
                    ? RitamSurfaceStyleResolver.nightIncreasedContrastEdgeOpacity
                    : RitamSurfaceStyleResolver.dayIncreasedContrastEdgeOpacity
            )
            : palette.hairline
        let borderWidth: CGFloat = contrast == .increased ? 1.0 : 0.5
        HStack(alignment: .center, spacing: NotebookSpacing.sm) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(title).titleRounded(.title2, weight: .bold).foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                if let subtitleChip {
                    Text(subtitleChip).font(.footnote.weight(.semibold)).foregroundStyle(palette.tintDelightInk)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, NotebookSpacing.sm).padding(.vertical, NotebookSpacing.xxs)
                        .background(Capsule().fill(palette.tintDelight))
                        .overlay(
                            Capsule().strokeBorder(
                                palette.tintDelightInk.opacity(contrast == .increased ? 0.70 : 0.18),
                                lineWidth: borderWidth
                            )
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            HStack(spacing: NotebookSpacing.xs) {
                Button(action: onToggleTheme) {
                    Image(systemName: isNight ? "sun.max.fill" : "moon.fill")
                        .font(.body.weight(.semibold)).symbolRenderingMode(.hierarchical)
                        .foregroundStyle(isNight ? palette.tintDelightInk : palette.accent)
                        .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                        .background(Circle().fill(palette.surface))
                        .overlay(Circle().strokeBorder(buttonBorderColor, lineWidth: borderWidth))
                        .accessibilityHidden(true)
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(toggleLabel)
                .accessibilityValue(isNight ? l10n.themeNightName : l10n.themeDayName)
                .accessibilityIdentifier("home.theme.toggle")

                Menu {
                    Button {
                        onOpenUtility(.handoff)
                    } label: {
                        Label(l10n.screenHandoffTitle, systemImage: "arrow.left.arrow.right")
                    }
                    .accessibilityIdentifier("toolbar.handoff")
                    Button(l10n.screenCheckupTitle, systemImage: "doc.text") { onOpenUtility(.checkup) }
                    Button(l10n.screenPostcardTitle, systemImage: "envelope.open") { onOpenUtility(.postcard) }
                    Divider()
                    Button(l10n.screenSettingsTitle, systemImage: "gearshape") { onOpenUtility(.settings) }
                } label: {
                    Image(systemName: "ellipsis")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                        .background(Circle().fill(palette.surface))
                        .overlay(Circle().strokeBorder(buttonBorderColor, lineWidth: borderWidth))
                        .accessibilityHidden(true)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(l10n.moreMenuTitle)
                .accessibilityIdentifier("home.header.menu")
            }
        }
    }
}
