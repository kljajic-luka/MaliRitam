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

    var body: some View {
        let freshness = NotebookFormatting.recentRelativeFreshness(for: event, now: now, locale: locale)
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: volumeUnit)

        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                Button(action: onEdit) {
                    HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                        HistoryCategoryIconChip(
                            symbolName: symbolName(for: event.kind),
                            background: palette.tint(for: event.kind),
                            ink: palette.tintInk(for: event.kind)
                        )
                        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                            HistoryRowTimestampHeader(
                                timeLabel: formattedEventTimeLabel,
                                freshness: freshness,
                                palette: palette
                            )
                            Text(summary)
                                .font(.subheadline).monospacedDigit()
                                .foregroundStyle(palette.secondaryText)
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

    private var formattedEventTimeLabel: String {
        let startClock = SerbianFormatter.formatClock24(event.occurredAtUtc, in: timeZone)
        let offsetSuffix = HistoryRowTimestampHeader.offsetSuffix(
            for: event.occurredAtUtc,
            enteredOffset: event.enteredUtcOffsetSeconds,
            in: timeZone
        )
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

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    var body: some View {
        HStack(alignment: .top, spacing: NotebookSpacing.xs) {
            Button(action: onEdit) {
                HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                    HistoryCategoryIconChip(
                        symbolName: "lock.shield.fill",
                        background: palette.elevatedSurface,
                        ink: palette.accent
                    )
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        HistoryRowTimestampHeader(timeLabel: timeLabel, freshness: freshness, palette: palette)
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
                        careBadges
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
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

    private var timeLabel: String {
        let clock = SerbianFormatter.formatClock24(entry.recordedAtUtc, in: timeZone)
        let suffix = HistoryRowTimestampHeader.offsetSuffix(
            for: entry.recordedAtUtc,
            enteredOffset: entry.enteredUtcOffsetSeconds,
            in: timeZone
        )
        return "\(clock)\(suffix)"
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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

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
        Label(pick("Privatno", "Private"), systemImage: "lock.fill")
            .font(.caption.weight(.medium))
            .foregroundStyle(palette.accent)
            .padding(.horizontal, NotebookSpacing.xs)
            .padding(.vertical, 3)
            .background(Capsule().fill(palette.elevatedSurface))
        if isArchivedItem {
            Text(pick("Arhivirano", "Archived"))
                .font(.caption.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .padding(.horizontal, NotebookSpacing.xs)
                .padding(.vertical, 3)
                .background(Capsule().fill(palette.elevatedSurface))
        }
    }
}

private struct HistoryRowTimestampHeader: View {
    let timeLabel: String
    let freshness: String?
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    static func offsetSuffix(for date: Date, enteredOffset: Int, in timeZone: TimeZone) -> String {
        let currentOffset = timeZone.secondsFromGMT(for: date)
        return enteredOffset != currentOffset ? " (\(SerbianFormatter.formatUtcOffset(enteredOffset)))" : ""
    }

    var body: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeLabel).number(.headline, weight: .semibold).foregroundStyle(palette.primaryText)
                if let freshness {
                    Text(freshness).font(.subheadline).monospacedDigit().foregroundStyle(palette.secondaryText)
                }
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                Text(timeLabel).number(.headline, weight: .semibold).foregroundStyle(palette.primaryText)
                if let freshness {
                    Text("· \(freshness)").font(.subheadline).monospacedDigit().foregroundStyle(palette.secondaryText)
                }
            }
        }
    }
}

private struct HistoryCategoryIconChip: View {
    let symbolName: String
    let background: Color
    let ink: Color

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let size: CGFloat = dynamicTypeSize.isAccessibilitySize ? 40 : 32
        ZStack {
            Circle().fill(background)
            Image(systemName: symbolName)
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(ink)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

private struct HistoryRowOverflowMenu: View {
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
