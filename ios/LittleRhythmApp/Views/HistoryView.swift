import LittleRhythmCore
import SwiftUI

/// Every entry, newest first ("Zapisi"). A map of one day stays above the list and follows it (`FD #32`, Q12). At
/// accessibility text sizes, and for private care alone, plain day headings with totals take its place. Rows have an
/// aligned time column and swipe Edit/Delete (a soft delete with Undo), and an empty day is one quiet "—" line.
public struct HistoryView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenCareManagement: (() -> Void)?
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onToggleTheme: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var editingEvent: BabyEvent?
    @State private var editingCareEntry: CareEntry?
    @State private var showCareManagementFallback = false
    @State var shownDay = HistoryShownDay()
    @Environment(\.dynamicTypeSize) var dynamicTypeSize

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onOpenCareManagement: (() -> Void)? = nil,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in },
        onToggleTheme: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.onOpenCareManagement = onOpenCareManagement
        self.onOpenUtility = onOpenUtility
        self.onToggleTheme = onToggleTheme
    }

    var l10n: L10n { store.l10n }
    var locale: AppLocale { store.preferences.preferredLocale }
    var now: Date { store.currentNow }
    var timeZone: TimeZone { store.currentTimeZone }
    private var resolvedSelect: ResolvedMotion {
        MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
    }

    public var body: some View {
        timelineList
            .ritamCanvasBackground(palette: palette)
            .sheet(item: $editingEvent) { event in
                // A bottle opens at full height: at half height Save would cover the rows without a hint of them.
                sheetStyled(
                    EventEditSheet(store: store, palette: palette, event: event),
                    detents: EventEditSheet.isBottle(event) ? [.large] : [.medium, .large])
            }
            .sheet(item: $editingCareEntry) { entry in
                sheetStyled(CareEntryEditSheet(store: store, palette: palette, entry: entry))
            }
            .sheet(isPresented: $showCareManagementFallback) {
                sheetStyled(CareItemsManagementSheet(store: store, palette: palette))
            }
    }

    private var timelineList: some View {
        let archivedCareIds = Set(store.archivedCareItems.map(\.id))
        let days = HistoryTimelineBuilder.buildDaySections(
            filter: store.historyFilter,
            filteredEvents: store.filteredEventsForHistory,
            careEntries: store.careEntries,
            now: now,
            timeZone: timeZone
        )
        // Without a map, a day on which a sleep only ends has nothing to show under a filter.
        let sections = pinsHeader || store.historyFilter == .all ? days : days.filter { !$0.isEmptyDay }
        let itemIds = sections.flatMap { section in
            section.isEmptyDay ? ["empty-\(section.dateKey)"] : section.items.map(\.id)
        }
        let showsMap = pinsHeader && store.historyFilter != .care && !sections.isEmpty

        return ScrollViewReader { proxy in
            VStack(spacing: 0) {
                if pinsHeader { pinnedHeader(sections: sections, list: proxy) }
                List {
                    if showsMap {
                        Section {
                            careManagementRow
                            ForEach(sections) {
                                mappedDay($0, newest: sections[0].id, archivedCareIds: archivedCareIds)
                            }
                            if sections.count > 1 {
                                // Room for the oldest day to reach the top of the list, where the map picks it up.
                                Color.clear.frame(height: 220).plainRow(EdgeInsets()).accessibilityHidden(true)
                            }
                        } header: {
                            dayMap(sections: sections, list: proxy)
                        }
                    } else {
                        rowsWithoutMap(sections, archivedCareIds: archivedCareIds)
                    }
                }
                .listStyle(.plain)
                .contentMargins(.top, showsMap ? 0 : nil, for: .scrollContent)
                .environment(\.defaultMinListHeaderHeight, 0)
                .scrollContentBackground(.hidden).background(Color.clear)
                .motion(.appear, value: itemIds)
                .onChange(of: itemIds) { _, _ in shownDay.holdDay() }
            }
        }
    }

    @ViewBuilder
    private func rowsWithoutMap(_ sections: [HistoryDaySection], archivedCareIds: Set<UUID>) -> some View {
        if !pinsHeader {
            titleBlock.plainRow(rowInsets(top: NotebookSpacing.xs, bottom: NotebookSpacing.xxs))
            HistoryFilterBar(selectedFilter: $store.historyFilter, l10n: l10n, palette: palette)
                .plainRow(EdgeInsets())
        }
        careManagementRow
        if sections.isEmpty {
            HistoryEmptyStateContent(
                filter: store.historyFilter,
                totalEntryCount: store.history.count + store.careEntries.filter { !$0.isDeleted }.count,
                l10n: l10n, palette: palette, onOpenCareManagement: openCareManagement,
                onShowAll: { withAnimation(resolvedSelect.animation) { store.historyFilter = .all } }
            )
            .plainRow(rowInsets(top: NotebookSpacing.xs, bottom: NotebookSpacing.md))
        }
        ForEach(sections) { daySection($0, archivedCareIds: archivedCareIds) }
    }

    private var careManagementRow: some View {
        HistoryCareManagementRow(
            title: l10n.careSectionTitle, actionLabel: l10n.historyManageCareAction, palette: palette,
            action: openCareManagement
        )
        .showsDayAtTop(nil, in: shownDay)
        .plainRow(rowInsets(top: NotebookSpacing.sm, bottom: NotebookSpacing.sm))
        .id(Self.topRowId)
    }

    func dayTitle(_ section: HistoryDaySection) -> String {
        SerbianFormatter.formatDayHeading(for: section.dateKey, now: now, timeZone: timeZone, locale: locale)
    }

    private func daySection(_ section: HistoryDaySection, archivedCareIds: Set<UUID>) -> some View {
        Section {
            dayRows(section, archivedCareIds: archivedCareIds)
        } header: {
            HistoryDayStickyHeader(
                title: dayTitle(section),
                factsSummary: section.facts.formattedSummary(locale: locale),
                palette: palette
            )
            .listRowInsets(EdgeInsets())
        }
        .textCase(nil)
    }

    @ViewBuilder
    func dayRows(_ section: HistoryDaySection, archivedCareIds: Set<UUID>) -> some View {
        let firstId = section.items.first?.id
        let lastId = section.items.last?.id
        if section.isEmptyDay {
            HistoryEmptyDayRow(l10n: l10n, palette: palette, isFiltered: store.historyFilter != .all)
                .showsDayAtTop(section.dateKey, in: shownDay)
                .plainRow(rowInsets(top: 0, bottom: NotebookSpacing.sm))
                .accessibilityIdentifier("zapisi.emptyDay.\(section.dateKey)")
        }
        ForEach(section.items) { item in
            let position = HistoryRowPosition.resolve(isFirst: item.id == firstId, isLast: item.id == lastId)
            ledgerRowContainer(item: item, position: position, archivedCareIds: archivedCareIds)
                .showsDayAtTop(section.dateKey, in: shownDay)
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                    Button(role: .destructive) {
                        deleteImmediatelyWithUndo(item)
                    } label: {
                        Label(l10n.deleteAction, systemImage: "trash")
                    }
                    .tint(palette.warningAccent)
                    Button {
                        openEditor(for: item)
                    } label: {
                        Label(l10n.editAction, systemImage: "pencil")
                    }
                    .tint(palette.accent)
                }
                .plainRow(rowInsets(top: 0, bottom: position == .last || position == .single ? NotebookSpacing.sm : 0))
        }
    }

    private func ledgerRowContainer(
        item: HistoryTimelineItem,
        position: HistoryRowPosition,
        archivedCareIds: Set<UUID>
    ) -> some View {
        let shape = UnevenRoundedRectangle(cornerRadii: position.cornerRadii, style: .continuous)
        return VStack(spacing: 0) {
            if position.showsTopDivider {
                NotebookHairlineDivider(palette: palette)
            }
            timelineItemRow(item: item, archivedCareIds: archivedCareIds)
                .modifier(HistoryPickedRow(event: item.event, shownDay: shownDay, palette: palette))
        }
        .background(shape.fill(palette.surface))
        .overlay(shape.strokeBorder(palette.border, lineWidth: 1).padding(position.borderPadding))
        .clipShape(shape)
    }

    @ViewBuilder
    private func timelineItemRow(item: HistoryTimelineItem, archivedCareIds: Set<UUID>) -> some View {
        let resumable = store.resumableTimers
        switch item {
        case .event(let event):
            HistoryEventRow(
                event: event,
                now: now,
                timeZone: timeZone,
                locale: locale,
                volumeUnit: store.babyProfile.volumeUnit,
                l10n: l10n,
                palette: palette,
                authorLine: store.zajednoAuthorLine(for: event, in: timeZone),
                isResumable: resumable.isResumable(eventId: event.id),
                isSubmitting: store.isSubmitting,
                onResume: { Task { _ = await store.resumeRecentEvent(id: event.id) } },
                onEdit: { openEditor(for: item) },
                onRequestDelete: { deleteImmediatelyWithUndo(item) }
            )
        case .care(let entry):
            HistoryCareRow(
                entry: entry,
                isArchivedItem: archivedCareIds.contains(entry.itemId),
                now: now,
                timeZone: timeZone,
                locale: locale,
                l10n: l10n,
                palette: palette,
                onEdit: { openEditor(for: item) },
                onRequestDelete: { deleteImmediatelyWithUndo(item) }
            )
        }
    }

}

extension HistoryView {
    func rowInsets(top: CGFloat, bottom: CGFloat) -> EdgeInsets {
        let inset = NotebookSpacing.screenInset
        return EdgeInsets(top: top, leading: inset, bottom: bottom, trailing: inset)
    }

    private func sheetStyled<Content: View>(
        _ content: Content, detents: Set<PresentationDetent> = [.medium, .large]
    ) -> some View {
        content
            .presentationDetents(detents)
            .presentationDragIndicator(.visible)
            .ritamSheetPresentation(palette: palette)
            .tint(palette.accent)
            .hapticsEnabled(store.preferences.hapticsEnabled)
            .motionClock(store.clock)
    }

    private func openCareManagement() {
        if let onOpenCareManagement { onOpenCareManagement() } else { showCareManagementFallback = true }
    }

    private func openEditor(for item: HistoryTimelineItem) {
        store.dismissError()
        switch item {
        case .event(let event): editingEvent = event
        case .care(let entry): editingCareEntry = entry
        }
    }

    private func deleteImmediatelyWithUndo(_ item: HistoryTimelineItem) {
        shownDay.holdDay()  // A swiped row closes up at once, before the store has changed.
        switch item {
        case .event(let event): Task { await store.deleteEvent(id: event.id) }
        case .care(let entry): Task { await store.deleteCareEntry(id: entry.id) }
        }
    }
}
