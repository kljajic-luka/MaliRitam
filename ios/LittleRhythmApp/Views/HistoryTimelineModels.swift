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

    /// `nil` for private care.
    var event: BabyEvent? {
        if case .event(let event) = self { return event }
        return nil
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
    let facts: HistoryDayFacts

    var id: String { dateKey }
    var isEmptyDay: Bool { items.isEmpty }
}

enum HistoryTimelineBuilder {
    /// Newest day first. A day on which a sleep from the day before ends counts too, for its part on the map.
    static func buildDaySections(
        filter: HistoryFilter,
        filteredEvents: [BabyEvent],
        careEntries: [CareEntry],
        now: Date,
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
            let key = HistoryDayGapBuilder.isoDayKey(for: item.timestampUtc, calendar: calendar)
            grouped[key, default: []].append(item)
            if let event = item.event, event.kind == .sleep {
                grouped[HistoryDayGapBuilder.lastDayKey(of: event, calendar: calendar), default: []] += []
            }
        }

        let orderedKeys: [String]
        if filter == .all {
            orderedKeys = HistoryDayGapBuilder.expandDayKeys(
                loggedDateKeys: Array(grouped.keys),
                now: now,
                timeZone: timeZone
            )
        } else {
            orderedKeys = grouped.keys.sorted(by: >)
        }

        return orderedKeys.map { key in
            let items = (grouped[key] ?? []).sorted { lhs, rhs in
                if lhs.timestampUtc != rhs.timestampUtc {
                    return lhs.timestampUtc > rhs.timestampUtc
                }
                return lhs.id > rhs.id
            }
            let dayEvents = items.compactMap(\.event)
            let dayCare = items.compactMap { item -> CareEntry? in
                if case .care(let entry) = item { return entry }
                return nil
            }
            let facts = HistoryDayFacts.compute(events: dayEvents, careEntries: dayCare)
            return HistoryDaySection(dateKey: key, items: items, facts: facts)
        }
    }
}

extension HistoryFilter {
    static let allOrderedCases: [HistoryFilter] = [.all, .sleep, .feed, .diaper, .tummyTime, .care]

    var identifierSlug: String {
        switch self {
        case .all: return "all"
        case .sleep: return "sleep"
        case .feed: return "feed"
        case .diaper: return "diaper"
        case .tummyTime: return "tummyTime"
        case .care: return "care"
        }
    }

    func title(using l10n: L10n) -> String {
        switch self {
        case .all: return l10n.filterAll
        case .sleep: return l10n.historyFilterSleep
        case .feed: return l10n.actionFeed
        case .diaper: return l10n.historyFilterDiapers
        case .tummyTime: return l10n.tummyTimeTitle
        case .care: return l10n.careSectionTitle
        }
    }
}

enum HistoryRowPosition {
    case single
    case first
    case middle
    case last

    static func resolve(isFirst: Bool, isLast: Bool) -> HistoryRowPosition {
        if isFirst && isLast { return .single }
        if isFirst { return .first }
        if isLast { return .last }
        return .middle
    }

    var cornerRadii: RectangleCornerRadii {
        let radius = NotebookSpacing.surfaceCornerRadius
        switch self {
        case .single:
            return RectangleCornerRadii(
                topLeading: radius,
                bottomLeading: radius,
                bottomTrailing: radius,
                topTrailing: radius
            )
        case .first:
            return RectangleCornerRadii(topLeading: radius, bottomLeading: 0, bottomTrailing: 0, topTrailing: radius)
        case .middle:
            return RectangleCornerRadii(topLeading: 0, bottomLeading: 0, bottomTrailing: 0, topTrailing: 0)
        case .last:
            return RectangleCornerRadii(topLeading: 0, bottomLeading: radius, bottomTrailing: radius, topTrailing: 0)
        }
    }

    var showsTopDivider: Bool {
        self == .middle || self == .last
    }

    var borderPadding: EdgeInsets {
        switch self {
        case .single: return EdgeInsets()
        case .first: return EdgeInsets(top: 0, leading: 0, bottom: -1, trailing: 0)
        case .middle: return EdgeInsets(top: -1, leading: 0, bottom: -1, trailing: 0)
        case .last: return EdgeInsets(top: -1, leading: 0, bottom: 0, trailing: 0)
        }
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
                            .symbolRenderingMode(.hierarchical)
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
        .buttonStyle(PressableButtonStyle())
    }
}
