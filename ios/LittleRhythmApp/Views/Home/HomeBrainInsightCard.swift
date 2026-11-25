import LittleRhythmCore
import SwiftUI

struct HomeBrainInsightCard: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let locale: AppLocale
    @Binding var insightIndex: Int
    @Binding var isExpanded: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var l10n: L10n { store.l10n }

    var body: some View {
        let insights = store.contextualInsights
        if !insights.isEmpty {
            let safeIndex = ((insightIndex % insights.count) + insights.count) % insights.count
            let insight = insights[safeIndex]

            DisclosureGroup(isExpanded: $isExpanded) {
                insightContent(insight: insight, totalCount: insights.count)
                    .padding(.top, NotebookSpacing.sm)
            } label: {
                Text(l10n.brainInsightSectionTitle)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .tint(palette.accent)
            .padding(NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isExpanded)
        }
    }

    private func insightContent(insight: BrainMicroInsight, totalCount: Int) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(insight.contextBadge(for: locale))
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.accent)

            Text(insight.title(for: locale))
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(insight.body(for: locale))
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            Text("\(insight.researcher(for: locale)) · \(insight.institution(for: locale))")
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    nextInsightButton(totalCount: totalCount)
                    readScienceButton(articleId: insight.articleId)
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    nextInsightButton(totalCount: totalCount)
                    Spacer(minLength: NotebookSpacing.xs)
                    readScienceButton(articleId: insight.articleId)
                }
            }
        }
    }

    private func nextInsightButton(totalCount: Int) -> some View {
        Button {
            insightIndex = (insightIndex + 1) % max(1, totalCount)
        } label: {
            Text(l10n.brainInsightNextAction)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    private func readScienceButton(articleId: ScienceArticleID) -> some View {
        Button {
            store.openScienceArticle(articleId)
        } label: {
            HStack(spacing: NotebookSpacing.xxs) {
                Text(l10n.brainInsightReadMoreAction)
                Image(systemName: "arrow.right")
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.accent)
            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct HomeMomSupportStrip: View {
    let note: MomSupportNote
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette
    let onDismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            NotebookHairlineDivider(palette: palette)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(note.text(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        onDismiss()
                    } label: {
                        Text(l10n.dismissAction)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                            .frame(
                                minWidth: NotebookSpacing.minHitTarget,
                                minHeight: NotebookSpacing.minHitTarget,
                                alignment: .leading
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                    Text(note.text(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        onDismiss()
                    } label: {
                        Text(l10n.dismissAction)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, NotebookSpacing.xs)
    }
}
