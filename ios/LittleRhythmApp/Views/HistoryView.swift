import LittleRhythmCore
import SwiftUI

private enum HistoryTimelineItem: Identifiable {
    case event(BabyEvent)
    case care(CareEntry)

    var id: String {
        switch self {
        case .event(let e):
            return "event-\(e.id.uuidString)"
        case .care(let c):
            return "care-\(c.id.uuidString)"
        }
    }

    var timestampUtc: Date {
        switch self {
        case .event(let e):
            return e.occurredAtUtc
        case .care(let c):
            return c.recordedAtUtc
        }
    }
}

private struct HistoryDaySection: Identifiable {
    let dateKey: String
    let items: [HistoryTimelineItem]

    var id: String { dateKey }
}

/// Chronological history view ("Zapisi") in Quiet Bedside Notebook ledger style
/// with day grouping, category filtering, private care records, visible Edit/Delete actions, and Undo.
public struct HistoryView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenCareManagement: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var editingEvent: BabyEvent? = nil
    @State private var editingCareEntry: CareEntry? = nil
    @State private var showCareManagementFallback: Bool = false

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onOpenCareManagement: (() -> Void)? = nil
    ) {
        self.store = store
        self.palette = palette
        self.onOpenCareManagement = onOpenCareManagement
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    public var body: some View {
        let now = store.currentNow
        let tz = store.currentTimeZone
        let archivedCareIds = Set(store.archivedCareItems.map(\.id))
        let sections = buildDaySections(timeZone: tz)

        VStack(alignment: .leading, spacing: 0) {
            if let nickname = store.preferences.optionalBabyNickname, !nickname.isEmpty {
                Text(nickname)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.top, NotebookSpacing.xs)
            }

            filterBar

            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    careManagementActionRow

                    if sections.isEmpty {
                        emptyStateView
                    } else {
                        ForEach(sections) { section in
                            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                                Text(
                                    SerbianFormatter.formatDayHeading(
                                        for: section.dateKey,
                                        now: now,
                                        timeZone: tz,
                                        locale: locale
                                    )
                                )
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accent)

                                VStack(spacing: 0) {
                                    ForEach(Array(section.items.enumerated()), id: \.element.id) { index, item in
                                        if index > 0 {
                                            NotebookHairlineDivider(palette: palette)
                                        }
                                        switch item {
                                        case .event(let event):
                                            eventRow(event: event, now: now, tz: tz)
                                        case .care(let entry):
                                            careRow(
                                                entry: entry,
                                                isArchivedItem: archivedCareIds.contains(entry.itemId),
                                                now: now,
                                                tz: tz
                                            )
                                        }
                                    }
                                }
                                .notebookLedgerSurface(palette: palette)
                            }
                        }
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
        }
        .background(palette.background)
        .sheet(item: $editingEvent) { event in
            EventEditSheet(store: store, palette: palette, event: event)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
        }
        .sheet(item: $editingCareEntry) { entry in
            CareEntryEditSheet(store: store, palette: palette, entry: entry)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
        }
        .sheet(isPresented: $showCareManagementFallback) {
            CareItemsManagementSheet(store: store, palette: palette)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
        }
    }

    // MARK: - Filter Bar & Care Management Entry

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: NotebookSpacing.xs) {
                filterChip(.all, title: l10n.filterAll)
                filterChip(.sleep, title: pick("San", "Sleep"))
                filterChip(.feed, title: l10n.actionFeed)
                filterChip(.diaper, title: pick("Pelene", "Diapers"))
                filterChip(.tummyTime, title: l10n.tummyTimeTitle)
                filterChip(.care, title: l10n.careSectionTitle)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.sm)
        }
        .background(palette.background)
    }

    private func filterChip(_ filter: HistoryFilter, title: String) -> some View {
        Button(title) {
            store.historyFilter = filter
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: store.historyFilter == filter,
                accent: palette.accent
            )
        )
    }

    private var careManagementActionRow: some View {
        Button {
            if let onOpenCareManagement {
                onOpenCareManagement()
            } else {
                showCareManagementFallback = true
            }
        } label: {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        Text(l10n.careSectionTitle)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(palette.primaryText)
                        Text(pick("Upravljaj negom", "Manage care"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.accent)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        Label(l10n.careSectionTitle, systemImage: "lock.shield")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                        Spacer(minLength: NotebookSpacing.xs)
                        Text(pick("Upravljaj negom", "Manage care"))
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

    private var emptyStateView: some View {
        let message: String = {
            if store.historyFilter == .care {
                return pick(
                    "Još nema zabeleženih stavki u ličnoj evidenciji.",
                    "No entries recorded in your private care log yet."
                )
            }
            let totalCount = store.history.count + store.careEntries.filter { !$0.isDeleted }.count
            return totalCount == 0 ? l10n.historyEmpty : l10n.historyEmptyFiltered
        }()

        return Text(message)
            .font(.body)
            .foregroundStyle(palette.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)
    }

    // MARK: - Day Grouping

    private func buildDaySections(timeZone: TimeZone) -> [HistoryDaySection] {
        var timeline: [HistoryTimelineItem] = []

        if store.historyFilter != .care {
            for event in store.filteredEventsForHistory where !event.isDeleted {
                timeline.append(.event(event))
            }
        }
        if store.historyFilter == .all || store.historyFilter == .care {
            for entry in store.careEntries where !entry.isDeleted {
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

        let sortedKeys = grouped.keys.sorted(by: >)
        return sortedKeys.map { key in
            let items = (grouped[key] ?? []).sorted { lhs, rhs in
                if lhs.timestampUtc != rhs.timestampUtc {
                    return lhs.timestampUtc > rhs.timestampUtc
                }
                return lhs.id > rhs.id
            }
            return HistoryDaySection(dateKey: key, items: items)
        }
    }

    // MARK: - Event Row

    private func eventRow(
        event: BabyEvent,
        now: Date,
        tz: TimeZone
    ) -> some View {
        let timeLabel = formattedEventTimeLabel(event: event, tz: tz)
        let freshness = NotebookFormatting.recentRelativeFreshness(
            for: event,
            now: now,
            locale: locale
        )
        let summary = SerbianFormatter.formatEventSummary(
            event,
            locale: locale,
            volumeUnit: store.babyProfile.volumeUnit
        )
        let noteText = eventNote(for: event)

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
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

            Text(summary)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if let noteText {
                Text(noteText)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }

            rowActionButtons(
                onEdit: {
                    store.dismissError()
                    editingEvent = event
                },
                onDelete: {
                    Task { await store.deleteEvent(id: event.id) }
                }
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    private func formattedEventTimeLabel(event: BabyEvent, tz: TimeZone) -> String {
        let startClock = SerbianFormatter.formatClock24(event.occurredAtUtc, in: tz)
        let currentOffset = tz.secondsFromGMT(for: event.occurredAtUtc)
        let offsetSuffix = event.enteredUtcOffsetSeconds != currentOffset
            ? " (\(SerbianFormatter.formatUtcOffset(event.enteredUtcOffsetSeconds)))"
            : ""

        if case let .sleep(details) = event.payload {
            let endClock = SerbianFormatter.formatClock24(details.endedAtUtc, in: tz)
            return "\(startClock)–\(endClock)\(offsetSuffix)"
        }
        return "\(startClock)\(offsetSuffix)"
    }

    private func eventNote(for event: BabyEvent) -> String? {
        let raw: String?
        switch event.payload {
        case .feed(let d): raw = d.note
        case .diaper(let d): raw = d.note
        case .sleep(let d): raw = d.note
        case .tummyTime(let d): raw = d.note
        }
        guard let trimmed = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    // MARK: - Care Entry Row

    private func careRow(
        entry: CareEntry,
        isArchivedItem: Bool,
        now: Date,
        tz: TimeZone
    ) -> some View {
        let clock = SerbianFormatter.formatClock24(entry.recordedAtUtc, in: tz)
        let currentOffset = tz.secondsFromGMT(for: entry.recordedAtUtc)
        let offsetSuffix = entry.enteredUtcOffsetSeconds != currentOffset
            ? " (\(SerbianFormatter.formatUtcOffset(entry.enteredUtcOffsetSeconds)))"
            : ""
        let timeLabel = "\(clock)\(offsetSuffix)"
        let elapsed = now.timeIntervalSince(entry.recordedAtUtc)
        let freshness: String? = (elapsed >= 0 && elapsed < 48 * 3600)
            ? SerbianFormatter.formatRelativeFreshness(from: entry.recordedAtUtc, to: now, locale: locale)
            : nil

        let verbLabel = entry.actionVerb == .giving
            ? pick("Davanje", "Given")
            : pick("Nanošenje", "Applied")

        var detailParts = [entry.itemNameSnapshot, verbLabel]
        if let loggedBy = entry.loggedByName?.trimmingCharacters(in: .whitespacesAndNewlines), !loggedBy.isEmpty {
            detailParts.append(loggedBy)
        }
        let summaryText = detailParts.joined(separator: " · ")

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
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

                    careBadges(isArchivedItem: isArchivedItem)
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

                    careBadges(isArchivedItem: isArchivedItem)
                }
            }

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

            rowActionButtons(
                onEdit: {
                    store.dismissError()
                    editingCareEntry = entry
                },
                onDelete: {
                    Task { await store.deleteCareEntry(id: entry.id) }
                }
            )
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    @ViewBuilder
    private func careBadges(isArchivedItem: Bool) -> some View {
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

    // MARK: - Visible Row Action Buttons

    @ViewBuilder
    private func rowActionButtons(
        onEdit: @escaping () -> Void,
        onDelete: @escaping () -> Void
    ) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                editButton(action: onEdit)
                deleteButton(action: onDelete)
            }
            .padding(.top, NotebookSpacing.xxs)
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                editButton(action: onEdit)
                deleteButton(action: onDelete)
            }
            .padding(.top, NotebookSpacing.xxs)
        }
    }

    private func editButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(l10n.editAction)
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

    private func deleteButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(l10n.deleteAction)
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

// MARK: - EventEditSheet (v2 — all 4 EventPayload cases)

/// Sheet for adjusting an existing recorded feed, diaper, sleep, or tummy time observation.
public struct EventEditSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let event: BabyEvent

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var occurredAtUtc: Date
    @State private var feedMethod: FeedMethod?
    @State private var breastSide: BreastSide?
    @State private var leftDurationSeconds: Int?
    @State private var rightDurationSeconds: Int?
    @State private var bottleContent: BottleContent?
    @State private var volumeMl: Int?
    @State private var diaperType: DiaperType?
    @State private var stoolNote: StoolNote?
    @State private var sleepEndedAtUtc: Date
    @State private var sleepTags: Set<SleepTag>
    @State private var tummyDurationMinutes: Int
    @State private var noteDraft: String
    private let originalFeedEndedAtUtc: Date?

    private let mlPresets = [30, 60, 90, 120, 150, 180]
    private let ozPresets: [Double] = [1.0, 2.0, 3.0, 4.0, 5.0, 6.0]
    private let tummyPresets = [3, 5, 10, 15]

    public init(store: AppStore, palette: NurseryPalette, event: BabyEvent) {
        self.store = store
        self.palette = palette
        self.event = event
        self._occurredAtUtc = State(initialValue: event.occurredAtUtc)

        switch event.payload {
        case .feed(let d):
            self._feedMethod = State(initialValue: d.method)
            self._breastSide = State(initialValue: d.breastSide)
            self._leftDurationSeconds = State(initialValue: d.leftDurationSeconds)
            self._rightDurationSeconds = State(initialValue: d.rightDurationSeconds)
            self._bottleContent = State(initialValue: d.bottleContent)
            self._volumeMl = State(initialValue: d.volumeMl)
            self._diaperType = State(initialValue: nil)
            self._stoolNote = State(initialValue: nil)
            self._sleepEndedAtUtc = State(initialValue: event.occurredAtUtc.addingTimeInterval(3600))
            self._sleepTags = State(initialValue: [])
            self._tummyDurationMinutes = State(initialValue: 3)
            self._noteDraft = State(initialValue: d.note ?? "")
            self.originalFeedEndedAtUtc = d.endedAtUtc

        case .diaper(let d):
            self._feedMethod = State(initialValue: nil)
            self._breastSide = State(initialValue: nil)
            self._leftDurationSeconds = State(initialValue: nil)
            self._rightDurationSeconds = State(initialValue: nil)
            self._bottleContent = State(initialValue: nil)
            self._volumeMl = State(initialValue: nil)
            self._diaperType = State(initialValue: d.diaperType)
            self._stoolNote = State(initialValue: d.stoolNote)
            self._sleepEndedAtUtc = State(initialValue: event.occurredAtUtc.addingTimeInterval(3600))
            self._sleepTags = State(initialValue: [])
            self._tummyDurationMinutes = State(initialValue: 3)
            self._noteDraft = State(initialValue: d.note ?? "")
            self.originalFeedEndedAtUtc = nil

        case .sleep(let d):
            self._feedMethod = State(initialValue: nil)
            self._breastSide = State(initialValue: nil)
            self._leftDurationSeconds = State(initialValue: nil)
            self._rightDurationSeconds = State(initialValue: nil)
            self._bottleContent = State(initialValue: nil)
            self._volumeMl = State(initialValue: nil)
            self._diaperType = State(initialValue: nil)
            self._stoolNote = State(initialValue: nil)
            self._sleepEndedAtUtc = State(initialValue: d.endedAtUtc)
            self._sleepTags = State(initialValue: Set(d.tags))
            self._tummyDurationMinutes = State(initialValue: 3)
            self._noteDraft = State(initialValue: d.note ?? "")
            self.originalFeedEndedAtUtc = nil

        case .tummyTime(let d):
            self._feedMethod = State(initialValue: nil)
            self._breastSide = State(initialValue: nil)
            self._leftDurationSeconds = State(initialValue: nil)
            self._rightDurationSeconds = State(initialValue: nil)
            self._bottleContent = State(initialValue: nil)
            self._volumeMl = State(initialValue: nil)
            self._diaperType = State(initialValue: nil)
            self._stoolNote = State(initialValue: nil)
            self._sleepEndedAtUtc = State(initialValue: event.occurredAtUtc.addingTimeInterval(3600))
            self._sleepTags = State(initialValue: [])
            self._tummyDurationMinutes = State(initialValue: d.durationMinutes)
            self._noteDraft = State(initialValue: d.note ?? "")
            self.originalFeedEndedAtUtc = nil
        }
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                    }

                    if event.kind == .sleep {
                        VStack(spacing: 0) {
                            dateRow(title: l10n.sleepStartLabel, selection: $occurredAtUtc)
                            NotebookHairlineDivider(palette: palette)
                            dateRow(title: l10n.sleepEndLabel, selection: $sleepEndedAtUtc)
                        }
                        .notebookLedgerSurface(palette: palette)
                    } else {
                        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                            Text(l10n.timeSectionTitle)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.secondaryText)

                            DatePicker(
                                l10n.timeSectionTitle,
                                selection: $occurredAtUtc,
                                in: ...maxAllowedDate,
                                displayedComponents: [.date, .hourAndMinute]
                            )
                            .labelsHidden()
                            .tint(palette.accent)
                            .monospacedDigit()
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .nurseryCard(palette: palette)
                    }

                    switch event.kind {
                    case .feed:
                        feedFields
                    case .diaper:
                        diaperFields
                    case .sleep:
                        sleepFields
                    case .tummyTime:
                        tummyTimeFields
                    }

                    noteFieldSection

                    Button {
                        Task {
                            let payload = builtPayload()
                            let ok = await store.editEvent(
                                id: event.id,
                                occurredAtUtc: occurredAtUtc,
                                payload: payload
                            )
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.saveAction)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: 52
                        )
                    )
                    .disabled(store.isSubmitting)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.editTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) {
                        store.dismissError()
                        dismiss()
                    }
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                store.dismissError()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    @ViewBuilder
    private func dateRow(title: String, selection: Binding<Date>) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                DatePicker(
                    title,
                    selection: selection,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                Spacer(minLength: NotebookSpacing.xs)
                DatePicker(
                    title,
                    selection: selection,
                    in: ...maxAllowedDate,
                    displayedComponents: [.date, .hourAndMinute]
                )
                .labelsHidden()
                .tint(palette.accent)
                .monospacedDigit()
            }
            .padding(NotebookSpacing.md)
        }
    }

    // MARK: - Feed Fields

    private var feedFields: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.feedMethodTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    breastMethodButton
                    bottleMethodButton
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    breastMethodButton
                    bottleMethodButton
                }
            }

            if feedMethod == .breast {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        sideButton(.left, title: l10n.sideLeft)
                        sideButton(.right, title: l10n.sideRight)
                        sideButton(.both, title: l10n.sideBoth)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        sideButton(.left, title: l10n.sideLeft)
                        sideButton(.right, title: l10n.sideRight)
                        sideButton(.both, title: l10n.sideBoth)
                    }
                }

                VStack(spacing: 0) {
                    durationStepperRow(
                        title: pick("Trajanje · leva", "Duration · left"),
                        seconds: $leftDurationSeconds
                    )
                    NotebookHairlineDivider(palette: palette)
                    durationStepperRow(
                        title: pick("Trajanje · desna", "Duration · right"),
                        seconds: $rightDurationSeconds
                    )
                }
                .notebookLedgerSurface(palette: palette)
            }

            if feedMethod == .bottle {
                Text(pick("Sadržaj flašice (opciono)", "Bottle content (optional)"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        bottleContentChip(.breastMilk, title: l10n.feedBottleBreastMilk)
                        bottleContentChip(.formula, title: l10n.feedBottleFormula)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        bottleContentChip(.breastMilk, title: l10n.feedBottleBreastMilk)
                        bottleContentChip(.formula, title: l10n.feedBottleFormula)
                    }
                }

                bottleVolumePicker
            }
        }
    }

    @ViewBuilder
    private var bottleVolumePicker: some View {
        let unspecifiedTitle = volumeUnit == .oz
            ? pick("Bez unosa oz", "No oz")
            : l10n.feedVolumeUnspecified

        LazyVGrid(columns: [GridItem(.adaptive(minimum: 88), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs) {
            Button(unspecifiedTitle) { volumeMl = nil }
                .buttonStyle(
                    NurseryChipButtonStyle(
                        palette: palette,
                        isSelected: volumeMl == nil,
                        accent: palette.accent
                    )
                )

            if volumeUnit == .oz {
                ForEach(ozPresets, id: \.self) { oz in
                    let targetMl = VolumeUnit.ozToMl(oz)
                    let label = SerbianFormatter.formatVolume(ml: targetMl, unit: .oz, locale: locale)
                    Button(label) {
                        volumeMl = (volumeMl == targetMl) ? nil : targetMl
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: volumeMl == targetMl,
                            accent: palette.accent
                        )
                    )
                }
            } else {
                ForEach(mlPresets, id: \.self) { ml in
                    Button("\(ml) ml") { volumeMl = (volumeMl == ml) ? nil : ml }
                        .buttonStyle(
                            NurseryChipButtonStyle(
                                palette: palette,
                                isSelected: volumeMl == ml,
                                accent: palette.accent
                            )
                        )
                }
            }
        }

        if volumeUnit == .oz {
            Stepper(
                value: Binding(
                    get: {
                        if let volumeMl {
                            return SerbianFormatter.mlToOz(volumeMl)
                        }
                        return 3.0
                    },
                    set: { newOz in
                        let clamped = min(16.5, max(0.5, newOz))
                        volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, VolumeUnit.ozToMl(clamped)))
                    }
                ),
                in: 0.5...16.5,
                step: 0.5
            ) {
                Text(volumeMl.map { SerbianFormatter.formatVolume(ml: $0, unit: .oz, locale: locale) } ?? unspecifiedTitle)
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
        } else {
            Stepper(
                value: Binding(
                    get: { volumeMl ?? 90 },
                    set: { volumeMl = min(EventValidator.maxVolumeMl, max(EventValidator.minVolumeMl, $0)) }
                ),
                in: EventValidator.minVolumeMl...EventValidator.maxVolumeMl,
                step: 5
            ) {
                Text(volumeMl.map { "\($0) ml" } ?? unspecifiedTitle)
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
        }
    }

    private func durationStepperRow(title: String, seconds: Binding<Int?>) -> some View {
        let minutesValue = (seconds.wrappedValue ?? 0) / 60
        let displayText: String = {
            guard let sec = seconds.wrappedValue, sec > 0 else {
                return pick("Bez unosa", "Not set")
            }
            return SerbianFormatter.formatDuration(seconds: TimeInterval(sec), locale: locale)
        }()

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Stepper(
                value: Binding(
                    get: { minutesValue },
                    set: { nextMinutes in
                        let clamped = min(EventValidator.maxFeedDurationSeconds / 60, max(0, nextMinutes))
                        seconds.wrappedValue = clamped == 0 ? nil : clamped * 60
                    }
                ),
                in: 0...(EventValidator.maxFeedDurationSeconds / 60),
                step: 1
            ) {
                HStack(spacing: NotebookSpacing.xs) {
                    Text(title)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                    Spacer(minLength: NotebookSpacing.xs)
                    Text(displayText)
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                }
            }
        }
        .padding(NotebookSpacing.md)
    }

    private var breastMethodButton: some View {
        Button {
            if feedMethod == .breast {
                feedMethod = nil
                breastSide = nil
                leftDurationSeconds = nil
                rightDurationSeconds = nil
            } else {
                feedMethod = .breast
                bottleContent = nil
                volumeMl = nil
            }
        } label: {
            Text(l10n.feedMethodBreast)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: feedMethod == .breast,
                accent: palette.accent
            )
        )
    }

    private var bottleMethodButton: some View {
        Button {
            if feedMethod == .bottle {
                feedMethod = nil
                bottleContent = nil
                volumeMl = nil
            } else {
                feedMethod = .bottle
                breastSide = nil
                leftDurationSeconds = nil
                rightDurationSeconds = nil
            }
        } label: {
            Text(l10n.feedMethodBottle)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: feedMethod == .bottle,
                accent: palette.accent
            )
        )
    }

    private func sideButton(_ side: BreastSide, title: String) -> some View {
        Button {
            breastSide = (breastSide == side) ? nil : side
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: breastSide == side,
                accent: palette.accent
            )
        )
    }

    private func bottleContentChip(_ content: BottleContent, title: String) -> some View {
        Button {
            bottleContent = (bottleContent == content) ? nil : content
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: bottleContent == content,
                accent: palette.accent
            )
        )
    }

    // MARK: - Diaper Fields

    private var diaperFields: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.diaperTypeTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    diaperButton(.wet, title: l10n.diaperWet)
                    diaperButton(.dirty, title: l10n.diaperDirty)
                    diaperButton(.both, title: l10n.diaperBoth)
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    diaperButton(.wet, title: l10n.diaperWet)
                    diaperButton(.dirty, title: l10n.diaperDirty)
                    diaperButton(.both, title: l10n.diaperBoth)
                }
            }

            if diaperType == .dirty || diaperType == .both {
                Text(pick("Izgled stolice (opciona beleška)", "Stool appearance (optional note)"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                    .padding(.top, NotebookSpacing.xs)

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs) {
                    ForEach(StoolNote.allCases, id: \.rawValue) { note in
                        let info = SerbianFormatter.formatStoolNote(note, locale: locale)
                        Button(info.label) {
                            stoolNote = (stoolNote == note) ? nil : note
                        }
                        .buttonStyle(
                            NurseryChipButtonStyle(
                                palette: palette,
                                isSelected: stoolNote == note,
                                accent: palette.accent
                            )
                        )
                    }
                }

                if let stoolNote {
                    let info = SerbianFormatter.formatStoolNote(stoolNote, locale: locale)
                    Text(info.observationNote)
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func diaperButton(_ type: DiaperType, title: String) -> some View {
        Button {
            if diaperType == type {
                diaperType = nil
                stoolNote = nil
            } else {
                diaperType = type
                if type == .wet {
                    stoolNote = nil
                }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: diaperType == type,
                accent: palette.accent
            )
        )
    }

    // MARK: - Sleep Fields

    private var sleepFields: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(pick("Oznake spavanja (opciono)", "Sleep tags (optional)"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 120), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs) {
                ForEach(SleepTag.allCases, id: \.rawValue) { tag in
                    let isSelected = sleepTags.contains(tag)
                    Button(sleepTagLabel(tag)) {
                        if isSelected {
                            sleepTags.remove(tag)
                        } else {
                            sleepTags.insert(tag)
                        }
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: isSelected,
                            accent: palette.accent
                        )
                    )
                }
            }
        }
    }

    private func sleepTagLabel(_ tag: SleepTag) -> String {
        switch tag {
        case .crib: return l10n.sleepTagCrib
        case .contact: return l10n.sleepTagContact
        case .stroller: return l10n.sleepTagStroller
        case .activeTwitchy: return l10n.sleepTagActive
        }
    }

    // MARK: - Tummy Time Fields

    private var tummyTimeFields: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(pick("Trajanje (min)", "Duration (min)"))
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 84), spacing: NotebookSpacing.xs)], spacing: NotebookSpacing.xs) {
                ForEach(tummyPresets, id: \.self) { mins in
                    Button("\(mins) min") {
                        tummyDurationMinutes = mins
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: tummyDurationMinutes == mins,
                            accent: palette.accent
                        )
                    )
                }
            }

            Stepper(
                value: $tummyDurationMinutes,
                in: EventValidator.minTummyTimeMinutes...EventValidator.maxTummyTimeMinutes,
                step: 1
            ) {
                Text("\(tummyDurationMinutes) min")
                    .font(.headline)
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            }
            .nurseryCard(palette: palette)
        }
    }

    // MARK: - Short Note Field

    private var noteFieldSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            HStack {
                Text(pick("Kratka beleška (opciono)", "Short note (optional)"))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
                Spacer()
                Text("\(noteDraft.count)/\(EventValidator.maxNoteLength)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(
                        noteDraft.count > EventValidator.maxNoteLength
                            ? palette.warningAccent
                            : palette.secondaryText
                    )
            }

            notebookTextField(
                pick("Npr. mirno, bez žurbe...", "e.g. calm, unhurried..."),
                text: $noteDraft,
                palette: palette,
                axis: .vertical
            )
            .lineLimit(1...3)
        }
    }

    private func builtPayload() -> EventPayload {
        let trimmedNote = noteDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNote: String? = trimmedNote.isEmpty ? nil : trimmedNote

        switch event.kind {
        case .feed:
            let preservedFeedEndedAtUtc: Date? = {
                guard feedMethod == .breast, let originalEnd = originalFeedEndedAtUtc else {
                    return nil
                }
                return originalEnd >= occurredAtUtc ? originalEnd : nil
            }()
            return .feed(FeedDetails(
                method: feedMethod,
                breastSide: feedMethod == .breast ? breastSide : nil,
                leftDurationSeconds: feedMethod == .breast ? leftDurationSeconds : nil,
                rightDurationSeconds: feedMethod == .breast ? rightDurationSeconds : nil,
                endedAtUtc: preservedFeedEndedAtUtc,
                bottleContent: feedMethod == .bottle ? bottleContent : nil,
                volumeMl: feedMethod == .bottle ? volumeMl : nil,
                note: finalNote
            ))
        case .diaper:
            return .diaper(DiaperDetails(
                diaperType: diaperType,
                stoolNote: (diaperType == .dirty || diaperType == .both) ? stoolNote : nil,
                note: finalNote
            ))
        case .sleep:
            let orderedTags = SleepTag.allCases.filter { sleepTags.contains($0) }
            return .sleep(SleepDetails(
                endedAtUtc: sleepEndedAtUtc,
                tags: orderedTags,
                note: finalNote
            ))
        case .tummyTime:
            return .tummyTime(TummyTimeDetails(
                durationMinutes: tummyDurationMinutes,
                note: finalNote
            ))
        }
    }
}

// MARK: - CareEntryEditSheet

public struct CareEntryEditSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let entry: CareEntry

    @Environment(\.dismiss) private var dismiss
    @State private var recordedAtUtc: Date
    @State private var loggedByDraft: String
    @State private var noteDraft: String

    public init(store: AppStore, palette: NurseryPalette, entry: CareEntry) {
        self.store = store
        self.palette = palette
        self.entry = entry
        self._recordedAtUtc = State(initialValue: entry.recordedAtUtc)
        self._loggedByDraft = State(initialValue: entry.loggedByName ?? "")
        self._noteDraft = State(initialValue: entry.note ?? "")
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(CareValidator.maxFutureSkewSeconds))
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                    }

                    Text(entry.itemNameSnapshot)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.timeSectionTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        DatePicker(
                            l10n.timeSectionTitle,
                            selection: $recordedAtUtc,
                            in: ...maxAllowedDate,
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .labelsHidden()
                        .tint(palette.accent)
                        .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .nurseryCard(palette: palette)

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(pick("Ko beleži (opciono)", "Logged by (optional)"))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        notebookTextField(
                            pick("Npr. Mama, Tata", "e.g. Mom, Dad"),
                            text: $loggedByDraft,
                            palette: palette
                        )
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        HStack {
                            Text(pick("Beleška (opciono)", "Note (optional)"))
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.secondaryText)
                            Spacer()
                            Text("\(noteDraft.count)/\(CareValidator.maxEntryNoteLength)")
                                .font(.caption)
                                .monospacedDigit()
                                .foregroundStyle(
                                    noteDraft.count > CareValidator.maxEntryNoteLength
                                        ? palette.warningAccent
                                        : palette.secondaryText
                                )
                        }

                        notebookTextField(
                            pick("Kratka beleška", "Short note"),
                            text: $noteDraft,
                            palette: palette,
                            axis: .vertical
                        )
                        .lineLimit(1...3)
                    }

                    Button {
                        Task {
                            let ok = await store.editCareEntry(
                                id: entry.id,
                                recordedAtUtc: recordedAtUtc,
                                loggedByName: loggedByDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? nil
                                    : loggedByDraft,
                                note: noteDraft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                    ? nil
                                    : noteDraft
                            )
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.saveAction)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: 52
                        )
                    )
                    .disabled(store.isSubmitting)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.editTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) {
                        store.dismissError()
                        dismiss()
                    }
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                store.dismissError()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }
}
