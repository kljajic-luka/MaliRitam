import LittleRhythmCore
import SwiftUI

/// Safe sleep fundamentals and pediatrician contact checklist rendered inside the `safeSleep` article.
struct NaukaSafeSleepBlock: View {
    let locale: AppLocale
    let palette: NurseryPalette

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    var body: some View {
        let controlShape = RoundedRectangle(
            cornerRadius: NotebookSpacing.controlCornerRadius,
            style: .continuous
        )

        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(pick("Osnovna pravila bezbednog sna", "Core safe-sleep rules"))
                    .titleRounded(.subheadline)
                    .foregroundStyle(palette.primaryText)

                VStack(spacing: 0) {
                    ForEach(Array(ScienceCatalog.safeSleepRules.enumerated()), id: \.element.id) { idx, rule in
                        if idx > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                            Text(rule.title(for: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accent)
                            Text(rule.detail(for: locale))
                                .font(.footnote)
                                .foregroundStyle(palette.primaryText)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(NotebookSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .background(controlShape.fill(palette.elevatedSurface))
                .overlay(controlShape.stroke(palette.border, lineWidth: 1))
                .clipShape(controlShape)
            }

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.subheadline.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(palette.warningAccent)
                        .accessibilityHidden(true)

                    Text(pick("Kada se odmah javiti pedijatru", "When to contact a pediatrician promptly"))
                        .titleRounded(.subheadline)
                        .foregroundStyle(palette.warningAccent)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(spacing: 0) {
                    ForEach(Array(ScienceCatalog.redFlagItems.enumerated()), id: \.element.id) { idx, flag in
                        if idx > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                            Text(flag.title(for: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.primaryText)
                            Text(flag.detail(for: locale))
                                .font(.footnote)
                                .foregroundStyle(palette.secondaryText)
                                .lineSpacing(3)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(NotebookSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .background(controlShape.fill(palette.elevatedSurface))
                .overlay(controlShape.stroke(palette.warningAccent.opacity(0.45), lineWidth: 1))
                .clipShape(controlShape)
            }
        }
    }
}
