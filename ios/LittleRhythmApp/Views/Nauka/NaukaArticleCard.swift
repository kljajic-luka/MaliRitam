import LittleRhythmCore
import SwiftUI

/// Expandable peer-reviewed developmental science article row inside the shared `Nauka` ledger.
/// Displays a rounded title, calm reading-time and attribution line, inline clickable citations,
/// and a visible non-medical reminder beside the card (`ADR-024`).
struct NaukaArticleCard: View {
    let article: ScienceArticle
    let isExpanded: Bool
    let l10n: L10n
    let locale: AppLocale
    let palette: NurseryPalette
    let onToggle: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    private var estimatedMinutes: Int {
        var words = article.summary(for: locale).split(whereSeparator: \.isWhitespace).count
        words += article.takeaway(for: locale).split(whereSeparator: \.isWhitespace).count
        for paragraph in article.paragraphs(for: locale) {
            words += paragraph.split(whereSeparator: \.isWhitespace).count
        }
        if article.id == .safeSleep {
            for rule in ScienceCatalog.safeSleepRules {
                words += rule.title(for: locale).split(whereSeparator: \.isWhitespace).count
                words += rule.detail(for: locale).split(whereSeparator: \.isWhitespace).count
            }
            for flag in ScienceCatalog.redFlagItems {
                words += flag.title(for: locale).split(whereSeparator: \.isWhitespace).count
                words += flag.detail(for: locale).split(whereSeparator: \.isWhitespace).count
            }
        }
        return max(1, Int((Double(words) / 150.0).rounded()))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            headerButton

            if isExpanded {
                NotebookHairlineDivider(palette: palette)
                expandedContent
                    .transition(.opacity)
            }
        }
    }

    private var headerButton: some View {
        Button(action: onToggle) {
            HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(article.title(for: locale))
                        .titleRounded(.headline)
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    metadataLine

                    Text(article.summary(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(3)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .font(.subheadline.weight(.regular))
                    .foregroundStyle(palette.accent)
                    .frame(minWidth: 28, minHeight: NotebookSpacing.minHitTarget, alignment: .topTrailing)
                    .accessibilityHidden(true)
            }
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityValue(
            isExpanded
                ? pick("Prošireno", "Expanded")
                : pick("Sažeto", "Collapsed")
        )
        .accessibilityHint(
            isExpanded
                ? pick("Dodirni da zatvoriš članak", "Tap to collapse article")
                : pick("Dodirni da pročitaš ceo članak", "Tap to read full article")
        )
    }

    private var metadataLine: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xxs) {
                Image(systemName: "book.closed")
                    .font(.caption.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)

                Text(l10n.scienceReadingMinutes(estimatedMinutes))
                    .number(.footnote, weight: .semibold)
                    .foregroundStyle(palette.accent)
            }

            Text(article.attribution(for: locale))
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var expandedContent: some View {
        let controlShape = RoundedRectangle(
            cornerRadius: NotebookSpacing.controlCornerRadius,
            style: .continuous
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            ForEach(Array(article.paragraphs(for: locale).enumerated()), id: \.offset) { _, paragraph in
                Text(paragraph)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HStack(alignment: .top, spacing: 0) {
                Capsule()
                    .fill(palette.accent)
                    .frame(width: 3)
                    .padding(.vertical, NotebookSpacing.xs)
                    .padding(.leading, NotebookSpacing.xs)

                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    Text(l10n.scienceTakeawayTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.accent)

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

            if article.id == .safeSleep {
                NaukaSafeSleepBlock(locale: locale, palette: palette)
            }

            citationSection

            HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                Image(systemName: "info.circle")
                    .font(.footnote.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.secondaryText)
                    .padding(.top, 2)
                    .accessibilityHidden(true)

                Text(l10n.scienceDisclaimer)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(NotebookSpacing.md)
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

                    VStack(spacing: 0) {
                        ForEach(Array(article.externalLinks.enumerated()), id: \.element.id) { idx, linkItem in
                            if let url = URL(string: linkItem.url) {
                                if idx > 0 {
                                    NotebookHairlineDivider(palette: palette)
                                }
                                Link(destination: url) {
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
}
