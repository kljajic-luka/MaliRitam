import LittleRhythmCore
import SwiftUI

/// Pinned Zapisi day heading paired with a quiet, facts-only observational daily summary.
struct HistoryDayStickyHeader: View {
    let title: String
    let factsSummary: String?
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 2) {
                    dayTitleText
                    if let factsSummary {
                        factsText(factsSummary, alignment: .leading)
                    }
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    dayTitleText
                    Spacer(minLength: NotebookSpacing.xs)
                    if let factsSummary {
                        factsText(factsSummary, alignment: .trailing)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, NotebookSpacing.screenInset)
        .padding(.top, NotebookSpacing.sm)
        .padding(.bottom, NotebookSpacing.xs)
        .background(palette.background)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var dayTitleText: some View {
        Text(title)
            .titleRounded(.subheadline, weight: .semibold)
            .foregroundStyle(palette.accent)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func factsText(_ text: String, alignment: TextAlignment) -> some View {
        Text(text)
            .font(.footnote)
            .monospacedDigit()
            .foregroundStyle(palette.secondaryText)
            .multilineTextAlignment(alignment)
            .fixedSize(horizontal: false, vertical: true)
    }
}

/// Single quiet "—" line rendered for empty days in Zapisi (sparse-day honesty, zero guilt).
struct HistoryEmptyDayRow: View {
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        HStack(spacing: NotebookSpacing.sm) {
            Text(l10n.historyEmptyDayPlaceholder)
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.xs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(l10n.historyEmptyDayAccessibilityLabel)
    }
}

/// Aligned monospaced 24-hour time column shared across Zapisi event and private-care rows.
struct HistoryTimeColumn: View {
    let startClock: String
    let endClock: String?
    let offsetSuffix: String?
    let palette: NurseryPalette
    let fixedColumn: Bool

    @ScaledMetric(relativeTo: .subheadline) private var columnWidth: CGFloat = 62

    static func offsetSuffix(for date: Date, enteredOffset: Int, in timeZone: TimeZone) -> String? {
        let currentOffset = timeZone.secondsFromGMT(for: date)
        guard enteredOffset != currentOffset else { return nil }
        return SerbianFormatter.formatUtcOffset(enteredOffset)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(startClock)
                .number(.subheadline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: false)
            if let endClock {
                Text("–\(endClock)")
                    .calmCaption(design: .rounded, weight: .medium).monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
            if let offsetSuffix {
                Text(offsetSuffix)
                    .calmCaption(.caption2)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .lineLimit(1)
                    .fixedSize(horizontal: true, vertical: false)
            }
        }
        .frame(minWidth: fixedColumn ? columnWidth : nil, alignment: .leading)
    }
}

struct HistoryCategoryIconChip: View {
    let symbolName: String
    let background: Color
    let ink: Color

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let size: CGFloat = dynamicTypeSize.isAccessibilitySize ? 36 : 28
        ZStack {
            Circle().fill(background)
            Image(systemName: symbolName)
                .calmCaption(weight: .regular)
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(ink)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

struct HistoryRowOverflowMenu: View {
    let l10n: L10n
    let palette: NurseryPalette
    let onEdit: () -> Void
    let onRequestDelete: () -> Void

    var body: some View {
        Menu {
            Button(action: onEdit) { Label(l10n.editAction, systemImage: "pencil") }
            Button(role: .destructive, action: onRequestDelete) { Label(l10n.deleteAction, systemImage: "trash") }
        } label: {
            Image(systemName: "ellipsis")
                .font(.body.weight(.regular))
                .foregroundStyle(palette.secondaryText)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(l10n.historyRowActionsLabel)
        .accessibilityIdentifier("zapisi.row.menu")
    }
}
