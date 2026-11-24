import LittleRhythmCore
import SwiftUI

struct HistoryEventRow: View {
    let event: BabyEvent
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let volumeUnit: VolumeUnit
    let l10n: L10n
    let palette: NurseryPalette
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let timeLabel = formattedEventTimeLabel
        let freshness = NotebookFormatting.recentRelativeFreshness(for: event, now: now, locale: locale)
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: volumeUnit)

        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            headerView(timeLabel: timeLabel, freshness: freshness)

            Text(summary)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let noteText = eventNote {
                Text(noteText)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HistoryRowActionButtons(
                palette: palette,
                editTitle: l10n.editAction,
                deleteTitle: l10n.deleteAction,
                onEdit: onEdit,
                onDelete: onDelete
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    @ViewBuilder
    private func headerView(timeLabel: String, freshness: String?) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeLabel)
                    .font(.headline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)

                if let freshness {
                    Text(freshness)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                }
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                Text(timeLabel)
                    .font(.headline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)

                if let freshness {
                    Text("· \(freshness)")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                }
            }
        }
    }

    private var formattedEventTimeLabel: String {
        let startClock = SerbianFormatter.formatClock24(event.occurredAtUtc, in: timeZone)
        let currentOffset = timeZone.secondsFromGMT(for: event.occurredAtUtc)
        let offsetSuffix =
            event.enteredUtcOffsetSeconds != currentOffset
            ? " (\(SerbianFormatter.formatUtcOffset(event.enteredUtcOffsetSeconds)))"
            : ""

        if case .sleep(let details) = event.payload {
            let endClock = SerbianFormatter.formatClock24(details.endedAtUtc, in: timeZone)
            return "\(startClock)–\(endClock)\(offsetSuffix)"
        }
        return "\(startClock)\(offsetSuffix)"
    }

    private var eventNote: String? {
        let raw: String?
        switch event.payload {
        case .feed(let details): raw = details.note
        case .diaper(let details): raw = details.note
        case .sleep(let details): raw = details.note
        case .tummyTime(let details): raw = details.note
        }
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }
}

struct HistoryCareRow: View {
    let entry: CareEntry
    let isArchivedItem: Bool
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            headerView

            Text(summaryText)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let note = entry.note?.trimmingCharacters(in: .whitespacesAndNewlines), !note.isEmpty {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            HistoryRowActionButtons(
                palette: palette,
                editTitle: l10n.editAction,
                deleteTitle: l10n.deleteAction,
                onEdit: onEdit,
                onDelete: onDelete
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    private var timeLabel: String {
        let clock = SerbianFormatter.formatClock24(entry.recordedAtUtc, in: timeZone)
        let currentOffset = timeZone.secondsFromGMT(for: entry.recordedAtUtc)
        let offsetSuffix =
            entry.enteredUtcOffsetSeconds != currentOffset
            ? " (\(SerbianFormatter.formatUtcOffset(entry.enteredUtcOffsetSeconds)))"
            : ""
        return "\(clock)\(offsetSuffix)"
    }

    private var freshness: String? {
        let elapsed = now.timeIntervalSince(entry.recordedAtUtc)
        guard elapsed >= 0 && elapsed < 48 * 3600 else { return nil }
        return SerbianFormatter.formatRelativeFreshness(from: entry.recordedAtUtc, to: now, locale: locale)
    }

    private var summaryText: String {
        let verbLabel = entry.actionVerb == .giving ? pick("Davanje", "Given") : pick("Nanošenje", "Applied")
        var detailParts = [entry.itemNameSnapshot, verbLabel]
        if let loggedBy = entry.loggedByName?.trimmingCharacters(in: .whitespacesAndNewlines), !loggedBy.isEmpty {
            detailParts.append(loggedBy)
        }
        return detailParts.joined(separator: " · ")
    }

    @ViewBuilder
    private var headerView: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeLabel)
                    .font(.headline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)

                if let freshness {
                    Text(freshness)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                }

                careBadges
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                Text(timeLabel)
                    .font(.headline.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)

                if let freshness {
                    Text("· \(freshness)")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                }

                Spacer(minLength: NotebookSpacing.xs)

                careBadges
            }
        }
    }

    private var careBadges: some View {
        HStack(spacing: NotebookSpacing.xs) {
            Label(pick("Privatno", "Private"), systemImage: "lock.fill")
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.accent)
                .padding(.horizontal, NotebookSpacing.xs)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(palette.elevatedSurface)
                )

            if isArchivedItem {
                Text(pick("Arhivirano", "Archived"))
                    .font(.caption.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .padding(.horizontal, NotebookSpacing.xs)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
            }
        }
    }
}
