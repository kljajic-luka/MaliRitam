import LittleRhythmCore
import SwiftUI

/// Shared single-row tab header (`UX appeal Item 5`): screen title + optional subtitle chip on the left,
/// circular moon/sun theme toggle and unified utility menu (`Za smenu` inside `"⋯"`) on the right.
struct RitamTabHeader: View {
    let title: String
    var subtitleChip: String?
    /// Only the empty Home passes this: one tap switches to the language named on the button.
    var onSwitchLanguage: ((AppLocale) -> Void)?
    let l10n: L10n
    let palette: NurseryPalette
    let onToggleTheme: () -> Void
    let onOpenUtility: (UtilitySheetKind) -> Void
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Symbols stop growing here, where they fill their 44 pt circles.
    private static let largestSymbolSize = DynamicTypeSize.accessibility1

    /// Three buttons beside the title would break its words at the largest text sizes, so there they go below it.
    private var stacksButtons: Bool { onSwitchLanguage != nil && dynamicTypeSize.isAccessibilitySize }

    /// At the largest text the words grow tall and the pads leave little room, so the buttons stay on the first line.
    /// Centered, they slid down to the pads, and the menu was drawn on top of the confirmation.
    private var buttonsAlignment: VerticalAlignment { dynamicTypeSize.isAccessibilitySize ? .top : .center }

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
        let layout =
            stacksButtons
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: NotebookSpacing.xs))
            : AnyLayout(HStackLayout(alignment: buttonsAlignment, spacing: NotebookSpacing.sm))
        layout {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(title).titleRounded(.title2, weight: .bold).foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                    // On the empty Home the name gives way, so the first-entry title shows without scrolling.
                    .dynamicTypeSize(...(stacksButtons ? .accessibility2 : .accessibility5))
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
            HStack(spacing: stacksButtons ? NotebookSpacing.lg : NotebookSpacing.xs) {
                if let onSwitchLanguage {
                    let other: AppLocale = l10n.locale == .srLatn ? .en : .srLatn
                    let code = other == .en ? "EN" : "SR"
                    Button {
                        onSwitchLanguage(other)
                    } label: {
                        Text(verbatim: code)
                            .font(.footnote.weight(.bold)).lineLimit(1).minimumScaleFactor(0.4)
                            .foregroundStyle(palette.primaryText)
                            .padding(.horizontal, NotebookSpacing.xs)
                            .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                            .background(Circle().fill(palette.surface))
                            .overlay(Circle().strokeBorder(buttonBorderColor, lineWidth: borderWidth))
                    }
                    .buttonStyle(PressableButtonStyle())
                    .accessibilityShowsLargeContentViewer { Text(verbatim: code) }
                    .accessibilityLabel(l10n.settingsLanguageLabel)
                    .accessibilityInputLabels([Text(verbatim: code), Text(l10n.settingsLanguageLabel)])
                    .accessibilityValue(l10n.locale == .srLatn ? "Srpski (latinica)" : "English")
                    .accessibilityIdentifier("home.header.language")
                }
                Button(action: onToggleTheme) {
                    Image(systemName: isNight ? "sun.max.fill" : "moon.fill")
                        .font(.body.weight(.semibold)).symbolRenderingMode(.hierarchical)
                        .dynamicTypeSize(...Self.largestSymbolSize)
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
                        .dynamicTypeSize(...Self.largestSymbolSize)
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
