import LittleRhythmCore
import SwiftUI

enum HistoryTimelineItem: Identifiable {
    case event(BabyEvent)
    case care(CareEntry)

    var id: String {
        switch self {
        case .event(let event):
            return "event-\(event.id.uuidString)"
        case .care(let entry):
            return "care-\(entry.id.uuidString)"
        }
    }

    var timestampUtc: Date {
        switch self {
        case .event(let event):
            return event.occurredAtUtc
        case .care(let entry):
            return entry.recordedAtUtc
        }
    }
}

struct HistoryDaySection: Identifiable {
    let dateKey: String
    let items: [HistoryTimelineItem]

    var id: String { dateKey }
}

enum HistoryTimelineBuilder {
    static func buildDaySections(
        filter: HistoryFilter,
        filteredEvents: [BabyEvent],
        careEntries: [CareEntry],
        timeZone: TimeZone
    ) -> [HistoryDaySection] {
        var timeline: [HistoryTimelineItem] = []

        if filter != .care {
            for event in filteredEvents where !event.isDeleted {
                timeline.append(.event(event))
            }
        }
        if filter == .all || filter == .care {
            for entry in careEntries where !entry.isDeleted {
                timeline.append(.care(entry))
            }
        }

        guard !timeline.isEmpty else { return [] }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        var grouped: [String: [HistoryTimelineItem]] = [:]
        for item in timeline {
            let comps = calendar.dateComponents([.year, .month, .day], from: item.timestampUtc)
            let key = String(
                format: "%04d-%02d-%02d",
                comps.year ?? 1970,
                comps.month ?? 1,
                comps.day ?? 1
            )
            grouped[key, default: []].append(item)
        }

        return grouped.keys.sorted(by: >).map { key in
            let items = (grouped[key] ?? []).sorted { lhs, rhs in
                if lhs.timestampUtc != rhs.timestampUtc {
                    return lhs.timestampUtc > rhs.timestampUtc
                }
                return lhs.id > rhs.id
            }
            return HistoryDaySection(dateKey: key, items: items)
        }
    }
}

struct HistoryRowActionButtons: View {
    let palette: NurseryPalette
    let editTitle: String
    let deleteTitle: String
    let onEdit: () -> Void
    let onDelete: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    editButton
                    deleteButton
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    editButton
                    deleteButton
                }
            }
        }
        .padding(.top, NotebookSpacing.xxs)
    }

    private var editButton: some View {
        Button(action: onEdit) {
            Text(editTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.accent)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private var deleteButton: some View {
        Button(action: onDelete) {
            Text(deleteTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.warningAccent)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

struct HistoryCareManagementRow: View {
    let title: String
    let actionLabel: String
    let palette: NurseryPalette
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Button(action: action) {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        Text(title)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)
                        Text(actionLabel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.accent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        Label(title, systemImage: "lock.shield")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                        Spacer(minLength: NotebookSpacing.xs)
                        Text(actionLabel)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.accent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(.horizontal, NotebookSpacing.md)
            .padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .fill(palette.surface)
            )
            .overlay(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .stroke(palette.border, lineWidth: 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
