import LittleRhythmCore
import SwiftUI

struct RhythmStageTimeline: View {
    let activeStage: DevelopmentalStage?
    let palette: NurseryPalette
    let locale: AppLocale

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Razvojne faze spavanja (0–12 meseci)", "Developmental sleep stages (0–12 months)"))
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            if activeStage == nil {
                Text(
                    pick(
                        "Dodaj uzrast u Podešavanjima da vidiš fazu.",
                        "Add baby age in Settings to highlight the matching stage."
                    )
                )
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            }

            stageRows
                .notebookLedgerSurface(palette: palette)
        }
    }

    private var stageRows: some View {
        VStack(spacing: 0) {
            RhythmStageRow(
                title: pick("1. mesec · Nepravilni ciklusi", "Month 1 · Irregular cycles"),
                subtitle: pick(
                    "Veza između hipotalamusa i moždanog stabla tek sazreva; spavanje je raspoređeno kroz ceo dan i noć.",
                    "Connections between the hypothalamus and brainstem are still forming; sleep spreads across day and night."
                ),
                currentLabel: pick("Trenutna faza", "Current stage"),
                isCurrent: activeStage == .month1,
                palette: palette
            )

            NotebookHairlineDivider(palette: palette)

            RhythmStageRow(
                title: pick("3–4. mesec · Cirkadijalni most", "Months 3–4 · Circadian bridge"),
                subtitle: pick(
                    "Uz dnevno svetlo i noćni mir postepeno počinje jasnije izdvajanje dužih noćnih blokova.",
                    "Alongside daytime light and nighttime calm, longer night stretches often begin to emerge."
                ),
                currentLabel: pick("Trenutna faza", "Current stage"),
                isCurrent: activeStage == .circadianBridge,
                palette: palette
            )

            NotebookHairlineDivider(palette: palette)

            RhythmStageRow(
                title: pick("8–12. mesec · Stabilniji noćni ritam", "Months 8–12 · Steadier night rhythm"),
                subtitle: pick(
                    "Noćni blokovi sna postaju duži, a dnevne dremke dobijaju predvidljiviji raspored.",
                    "Nighttime sleep stretches tend to lengthen and daytime naps often settle into steadier patterns."
                ),
                currentLabel: pick("Trenutna faza", "Current stage"),
                isCurrent: activeStage == .steadyRhythm,
                palette: palette
            )
        }
    }
}

private struct RhythmStageRow: View {
    let title: String
    let subtitle: String
    let currentLabel: String
    let isCurrent: Bool
    let palette: NurseryPalette

    var body: some View {
        HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(isCurrent ? palette.accent : palette.border)
                .frame(width: 4)
                .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                if isCurrent {
                    Text(currentLabel)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.accent)
                }

                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(NotebookSpacing.md)
        .background(isCurrent ? palette.elevatedSurface.opacity(0.6) : Color.clear)
        .accessibilityElement(children: .combine)
    }
}
