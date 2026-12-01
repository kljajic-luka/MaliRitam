import LittleRhythmCore
import SwiftUI

/// Scannable peer-reviewed developmental science article row inside the shared `Nauka` ledger.
/// Displays a neutral age tag, reading time, and rounded title opening `NaukaArticleDetailView`.
struct NaukaArticleCard: View {
    let article: ScienceArticle
    let l10n: L10n
    let locale: AppLocale
    let palette: NurseryPalette
    let onOpen: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    static func estimatedReadingMinutes(for article: ScienceArticle, locale: AppLocale) -> Int {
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
        let minutes = Self.estimatedReadingMinutes(for: article, locale: locale)
        Button(action: onOpen) {
            HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    eyebrowMetadata(minutes: minutes)

                    Text(article.title(for: locale))
                        .titleRounded(.headline)
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: "chevron.forward")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)
                        .frame(minWidth: 20, minHeight: NotebookSpacing.minHitTarget, alignment: .trailing)
                        .accessibilityHidden(true)
                }
            }
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(article.title(for: locale))
        .accessibilityValue("\(l10n.scienceAgeTag(for: article.id)), \(l10n.scienceReadingMinutes(minutes))")
        .accessibilityHint(l10n.scienceArticleOpenHint)
        .accessibilityIdentifier("nauka.article.\(article.id.rawValue)")
    }

    @ViewBuilder
    private func eyebrowMetadata(minutes: Int) -> some View {
        let tagBadge = Text(l10n.scienceAgeTag(for: article.id))
            .font(.footnote.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(palette.accent)
            .padding(.horizontal, NotebookSpacing.xs)
            .padding(.vertical, 3)
            .background(Capsule().fill(palette.elevatedSurface))

        let readingTime = Text(l10n.scienceReadingMinutes(minutes))
            .number(.footnote, weight: .medium)
            .foregroundStyle(palette.secondaryText)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                tagBadge
                readingTime
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                tagBadge
                readingTime
            }
        }
    }
}
