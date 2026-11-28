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
    var isResumable: Bool = false
    var isSubmitting: Bool = false
    var onResume: (() -> Void)?
    let onEdit: () -> Void
    let onRequestDelete: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: volumeUnit)

        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                Button(action: onEdit) {
                    rowMainContent(summary: summary)
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint(l10n.editAction)

                HistoryRowOverflowMenu(l10n: l10n, palette: palette, onEdit: onEdit, onRequestDelete: onRequestDelete)
            }

            if isResumable, let onResume {
                Button(action: onResume) {
                    Label(l10n.feedResumeAction, systemImage: "play.fill")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(palette.tintInk(for: event.kind))
                        .padding(.horizontal, NotebookSpacing.sm)
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                        .background(Capsule().fill(palette.tint(for: event.kind)))
                }
                .buttonStyle(PressableButtonStyle())
                .disabled(isSubmitting)
                .accessibilityIdentifier("zapisi.row.resume.\(event.kind.rawValue)")
            }
        }
        .padding(.leading, NotebookSpacing.md)
        .padding(.trailing, NotebookSpacing.xs)
        .padding(.vertical, NotebookSpacing.sm)
    }

    @ViewBuilder
    private func rowMainContent(summary: String) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack(spacing: NotebookSpacing.xs) {
                    HistoryCategoryIconChip(
                        symbolName: symbolName(for: event.kind),
                        background: palette.tint(for: event.kind),
                        ink: palette.tintInk(for: event.kind)
                    )
                    HistoryTimeColumn(
                        startClock: startClock,
                        endClock: sleepEndClock,
                        offsetSuffix: offsetSuffix,
                        palette: palette,
                        fixedColumn: false
                    )
                }
                summaryStack(summary: summary)
            }
        } else {
            HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                HistoryTimeColumn(
                    startClock: startClock,
                    endClock: sleepEndClock,
                    offsetSuffix: offsetSuffix,
                    palette: palette,
                    fixedColumn: true
                )
                HistoryCategoryIconChip(
                    symbolName: symbolName(for: event.kind),
                    background: palette.tint(for: event.kind),
                    ink: palette.tintInk(for: event.kind)
                )
                summaryStack(summary: summary)
            }
        }
    }

    private func summaryStack(summary: String) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(summary)
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let noteText = eventNote {
                Text(noteText)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var startClock: String {
        SerbianFormatter.formatClock24(event.occurredAtUtc, in: timeZone)
    }

    private var sleepEndClock: String? {
        if case .sleep(let details) = event.payload {
            return SerbianFormatter.formatClock24(details.endedAtUtc, in: timeZone)
        }
        return nil
    }

    private var offsetSuffix: String? {
        HistoryTimeColumn.offsetSuffix(
            for: event.occurredAtUtc,
            enteredOffset: event.enteredUtcOffsetSeconds,
            in: timeZone
        )
    }

    private var eventNote: String? {
        let raw: String?
        switch event.payload {
        case .feed(let details): raw = details.note
        case .diaper(let details): raw = details.note
        case .sleep(let details): raw = details.note
        case .tummyTime(let details): raw = details.note
        }
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else { return nil }
        return trimmed
    }

    private func symbolName(for kind: EventKind) -> String {
        switch kind {
        case .feed: return "drop.fill"
        case .diaper: return "leaf.fill"
        case .sleep: return "moon.zzz.fill"
        case .tummyTime: return "figure.play"
        }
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
    let onRequestDelete: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    var body: some View {
        HStack(alignment: .top, spacing: NotebookSpacing.xs) {
            Button(action: onEdit) {
                rowMainContent
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(l10n.editAction)

            HistoryRowOverflowMenu(l10n: l10n, palette: palette, onEdit: onEdit, onRequestDelete: onRequestDelete)
        }
        .padding(.leading, NotebookSpacing.md)
        .padding(.trailing, NotebookSpacing.xs)
        .padding(.vertical, NotebookSpacing.sm)
    }

    @ViewBuilder
    private var rowMainContent: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack(spacing: NotebookSpacing.xs) {
                    HistoryCategoryIconChip(
                        symbolName: "lock.shield.fill",
                        background: palette.elevatedSurface,
                        ink: palette.accent
                    )
                    HistoryTimeColumn(
                        startClock: startClock,
                        endClock: nil,
                        offsetSuffix: offsetSuffix,
                        palette: palette,
                        fixedColumn: false
                    )
                }
                careDetailsStack
            }
        } else {
            HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                HistoryTimeColumn(
                    startClock: startClock,
                    endClock: nil,
                    offsetSuffix: offsetSuffix,
                    palette: palette,
                    fixedColumn: true
                )
                HistoryCategoryIconChip(
                    symbolName: "lock.shield.fill",
                    background: palette.elevatedSurface,
                    ink: palette.accent
                )
                careDetailsStack
            }
        }
    }

    private var careDetailsStack: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(summaryText)
                .font(.subheadline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let note = entry.note?.trimmingCharacters(in: .whitespacesAndNewlines), !note.isEmpty {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            careBadges
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var startClock: String {
        SerbianFormatter.formatClock24(entry.recordedAtUtc, in: timeZone)
    }

    private var offsetSuffix: String? {
        HistoryTimeColumn.offsetSuffix(
            for: entry.recordedAtUtc,
            enteredOffset: entry.enteredUtcOffsetSeconds,
            in: timeZone
        )
    }

    private var summaryText: String {
        let verbLabel = entry.actionVerb == .giving ? pick("Davanje", "Given") : pick("Nanošenje", "Applied")
        var detailParts = [entry.itemNameSnapshot, verbLabel]
        if let loggedBy = entry.loggedByName?.trimmingCharacters(in: .whitespacesAndNewlines), !loggedBy.isEmpty {
            detailParts.append(loggedBy)
        }
        return detailParts.joined(separator: " · ")
    }

    private var careBadges: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    careBadgeItems
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    careBadgeItems
                }
            }
        }
        .padding(.top, 2)
    }

    @ViewBuilder
    private var careBadgeItems: some View {
        Label(l10n.historyCarePrivateBadge, systemImage: "lock.fill")
            .font(.caption.weight(.medium))
            .foregroundStyle(palette.accent)
            .padding(.horizontal, NotebookSpacing.xs)
            .padding(.vertical, 3)
            .background(Capsule().fill(palette.elevatedSurface))
        if isArchivedItem {
            Text(l10n.historyCareArchivedBadge)
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .padding(.horizontal, NotebookSpacing.xs)
                .padding(.vertical, 3)
                .background(Capsule().fill(palette.elevatedSurface))
        }
    }
}
