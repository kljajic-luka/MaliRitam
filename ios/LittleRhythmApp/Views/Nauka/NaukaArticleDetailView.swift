import LittleRhythmCore
import SwiftUI

/// Dedicated reading page for a peer-reviewed `Nauka` article.
/// Preserves existing article copy verbatim while always showing inline peer-reviewed
/// citations, official links, and the explicit non-medical reminder.
struct NaukaArticleDetailView: View {
    let article: ScienceArticle
    let l10n: L10n
    let locale: AppLocale
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .body) private var readingLineSpacing: CGFloat = 7

    private var estimatedMinutes: Int {
        NaukaArticleCard.estimatedReadingMinutes(for: article, locale: locale)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                headerBlock
                bodyBlock
                takeawayBlock

                if article.id == .safeSleep {
                    NaukaSafeSleepBlock(locale: locale, palette: palette)
                }

                citationSection
                nonMedicalReminderBlock
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .ritamCanvasBackground(palette: palette)
        #if os(iOS)
        .toolbar(.visible, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .toolbarBackground(palette.background, for: .navigationBar)
        #endif
        .accessibilityIdentifier("nauka.reader.\(article.id.rawValue)")
    }

    private var headerBlock: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(article.title(for: locale))
                .titleRounded(.title2, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            metadataRow

            Text(article.summary(for: locale))
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var metadataRow: some View {
        let ageBadge = Text(l10n.scienceAgeTag(for: article.id))
            .font(.footnote.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(palette.accent)
            .padding(.horizontal, NotebookSpacing.xs)
            .padding(.vertical, 3)
            .background(Capsule().fill(palette.elevatedSurface))

        let readingTime = HStack(spacing: NotebookSpacing.xxs) {
            Image(systemName: "book.closed")
                .font(.footnote.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(l10n.scienceReadingMinutes(estimatedMinutes))
                .number(.footnote, weight: .semibold)
                .foregroundStyle(palette.accent)
        }

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                ageBadge
                readingTime
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                ageBadge
                readingTime
            }
        }
    }

    private var bodyBlock: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            ForEach(Array(article.paragraphs(for: locale).enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .articleBodySerif()
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(readingLineSpacing)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var takeawayBlock: some View {
        let controlShape = RoundedRectangle(
            cornerRadius: NotebookSpacing.controlCornerRadius,
            style: .continuous
        )
        return HStack(alignment: .top, spacing: 0) {
            Capsule()
                .fill(palette.accent)
                .frame(width: 3)
                .padding(.vertical, NotebookSpacing.xs)
                .padding(.leading, NotebookSpacing.xs)

            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(l10n.scienceTakeawayTitle)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .accessibilityAddTraits(.isHeader)

                Text(article.takeaway(for: locale))
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, NotebookSpacing.sm)
            .padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(controlShape.fill(palette.elevatedSurface))
        .clipShape(controlShape)
    }

    private var citationSection: some View {
        let controlShape = RoundedRectangle(
            cornerRadius: NotebookSpacing.controlCornerRadius,
            style: .continuous
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    Text(l10n.scienceCitationSourceLabel)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)

                    Text(article.attribution(for: locale))
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    Text(l10n.scienceCitationSourceLabel)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)

                    Text(article.attribution(for: locale))
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            if !article.externalLinks.isEmpty {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(l10n.scienceOfficialReferencesTitle)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)
                        .accessibilityAddTraits(.isHeader)

                    VStack(spacing: 0) {
                        ForEach(Array(article.externalLinks.enumerated()), id: \.element.id) { idx, linkItem in
                            if let url = URL(string: linkItem.url) {
                                if idx > 0 {
                                    NotebookHairlineDivider(palette: palette)
                                }
                                NightSafeLink(
                                    url: url, title: linkItem.title(for: locale),
                                    detail: article.attribution(for: locale), palette: palette, l10n: l10n
                                ) {
                                    HStack(spacing: NotebookSpacing.sm) {
                                        Text(linkItem.title(for: locale))
                                            .font(.subheadline)
                                            .foregroundStyle(palette.accent)
                                            .multilineTextAlignment(.leading)
                                            .fixedSize(horizontal: false, vertical: true)
                                        Spacer(minLength: NotebookSpacing.xs)
                                        Image(systemName: "arrow.up.right")
                                            .font(.footnote.weight(.regular))
                                            .foregroundStyle(palette.accent)
                                            .accessibilityHidden(true)
                                    }
                                    .padding(.horizontal, NotebookSpacing.sm)
                                    .padding(.vertical, NotebookSpacing.xs)
                                    .frame(
                                        maxWidth: .infinity,
                                        minHeight: NotebookSpacing.minHitTarget,
                                        alignment: .leading
                                    )
                                    .contentShape(Rectangle())
                                }
                            }
                        }
                    }
                    .background(controlShape.fill(palette.elevatedSurface))
                    .overlay(controlShape.stroke(palette.border, lineWidth: 1))
                    .clipShape(controlShape)
                }
            }
        }
    }

    private var nonMedicalReminderBlock: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                Image(systemName: "info.circle")
                    .font(.footnote.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.accent)
                    .padding(.top, 2)
                    .accessibilityHidden(true)

                Text(l10n.scienceDisclaimer)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(l10n.healthDisclaimer)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .notebookLedgerSurface(palette: palette)
    }
}
