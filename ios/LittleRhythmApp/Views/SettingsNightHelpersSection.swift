import LittleRhythmCore
import SwiftUI

/// Collapsed-by-default bedside disclosure explaining opt-in Home Widget and 6 Siri/Action Button shortcuts.
public struct SettingsNightHelpersSection: View {
    let locale: AppLocale
    let title: String
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isExpanded: Bool = false

    public init(locale: AppLocale, title: String, palette: NurseryPalette) {
        self.locale = locale
        self.title = title
        self.palette = palette
    }

    public var body: some View {
        let tips = NightHelperTipsCatalog.tips(for: locale)

        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                ForEach(tips) { tip in
                    if tip.id != tips.first?.id {
                        NotebookHairlineDivider(palette: palette)
                    }
                    tipBlock(tip)
                }
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            Label(title, systemImage: "moon.stars")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isExpanded)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
    }

    private func tipBlock(_ tip: NightHelperTipsCatalog) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Label(tip.title, systemImage: tip.symbolName)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(tip.detail)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            if !tip.phrases.isEmpty {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    ForEach(tip.phrases, id: \.self) { phrase in
                        Text("“\(phrase)”")
                            .font(.footnote)
                            .foregroundStyle(palette.primaryText)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(NotebookSpacing.sm)
                .background {
                    RoundedRectangle(cornerRadius: 12)
                        .fill(palette.elevatedSurface)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
