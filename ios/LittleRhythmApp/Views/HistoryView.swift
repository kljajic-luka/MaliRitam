import LittleRhythmCore
import SwiftUI

/// Chronological history view ("Zapisi") in Calm Premium (ADR-024) day-grouped ledger style
/// with sticky day headers carrying facts-only totals, aligned monospaced time columns,
/// swipe Edit/Delete (immediate soft-delete into floating Undo), and one quiet "—" line for empty days.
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

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var resolvedSelect: ResolvedMotion {
        MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
    }

    public var body: some View {
        timelineList
            .ritamCanvasBackground(palette: palette)
            .sheet(item: $editingEvent) { event in
                sheetStyled(EventEditSheet(store: store, palette: palette, event: event))
            }
            .sheet(item: $editingCareEntry) { entry in
                sheetStyled(CareEntryEditSheet(store: store, palette: palette, entry: entry))
            }
            .sheet(isPresented: $showCareManagementFallback) {
                sheetStyled(CareItemsManagementSheet(store: store, palette: palette))
            }
    }

    private var timelineList: some View {
        let now = store.currentNow
        let timeZone = store.currentTimeZone
        let archivedCareIds = Set(store.archivedCareItems.map(\.id))
        let sections = HistoryTimelineBuilder.buildDaySections(
            filter: store.historyFilter,
            filteredEvents: store.filteredEventsForHistory,
            careEntries: store.careEntries,
            now: now,
            timeZone: timeZone
        )
        let itemIds = sections.flatMap { section in
            section.isEmptyDay ? ["empty-\(section.dateKey)"] : section.items.map(\.id)
        }
        let totalEntryCount = store.history.count + store.careEntries.filter { !$0.isDeleted }.count

        return List {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                RitamTabHeader(
                    title: l10n.tabHistory,
                    l10n: l10n,
                    palette: palette,
                    onToggleTheme: onToggleTheme,
                    onOpenUtility: onOpenUtility
                )
                if let nickname = store.preferences.optionalBabyNickname, !nickname.isEmpty {
                    Text(nickname)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                }
            }
            .listRowInsets(rowInsets(top: NotebookSpacing.xs, bottom: NotebookSpacing.xxs))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            HistoryFilterBar(selectedFilter: $store.historyFilter, l10n: l10n, palette: palette)
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)

            HistoryCareManagementRow(
                title: l10n.careSectionTitle,
                actionLabel: l10n.historyManageCareAction,
                palette: palette,
                action: openCareManagement
            )
            .listRowInsets(rowInsets(top: NotebookSpacing.sm, bottom: NotebookSpacing.sm))
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)

            if sections.isEmpty {
                HistoryEmptyStateContent(
                    filter: store.historyFilter,
                    totalEntryCount: totalEntryCount,
                    l10n: l10n,
                    palette: palette,
                    onOpenCareManagement: openCareManagement,
                    onShowAll: { withAnimation(resolvedSelect.animation) { store.historyFilter = .all } },
                    onGoHome: { store.selectedTab = .home }
                )
                .listRowInsets(rowInsets(top: NotebookSpacing.xs, bottom: NotebookSpacing.md))
                .listRowSeparator(.hidden)
                .listRowBackground(Color.clear)
            } else {
                ForEach(sections) { section in
                    daySection(section: section, archivedCareIds: archivedCareIds, now: now, timeZone: timeZone)
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .background(Color.clear)
        .motion(.appear, value: itemIds)
    }

    private func daySection(
        section: HistoryDaySection,
        archivedCareIds: Set<UUID>,
        now: Date,
        timeZone: TimeZone
    ) -> some View {
        Section {
            if section.isEmptyDay {
                HistoryEmptyDayRow(l10n: l10n, palette: palette)
                    .listRowInsets(rowInsets(top: 0, bottom: NotebookSpacing.sm))
                    .listRowSeparator(.hidden)
                    .listRowBackground(Color.clear)
                    .accessibilityIdentifier("zapisi.emptyDay.\(section.dateKey)")
            } else {
                daySectionRows(section: section, archivedCareIds: archivedCareIds, now: now, timeZone: timeZone)
            }
        } header: {
            HistoryDayStickyHeader(
                title: SerbianFormatter.formatDayHeading(
                    for: section.dateKey,
                    now: now,
                    timeZone: timeZone,
                    locale: locale
                ),
                factsSummary: section.facts.formattedSummary(locale: locale),
                palette: palette
            )
            .listRowInsets(EdgeInsets())
        }
        .textCase(nil)
    }

    private func daySectionRows(
        section: HistoryDaySection,
        archivedCareIds: Set<UUID>,
        now: Date,
        timeZone: TimeZone
    ) -> some View {
        let firstId = section.items.first?.id
        let lastId = section.items.last?.id
        return ForEach(section.items) { item in
            let position = HistoryRowPosition.resolve(isFirst: item.id == firstId, isLast: item.id == lastId)
            ledgerRowContainer(
                item: item,
                position: position,
                archivedCareIds: archivedCareIds,
                now: now,
                timeZone: timeZone
            )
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
            .listRowInsets(
                rowInsets(top: 0, bottom: position == .last || position == .single ? NotebookSpacing.sm : 0)
            )
            .listRowSeparator(.hidden)
            .listRowBackground(Color.clear)
        }
    }

    private func ledgerRowContainer(
        item: HistoryTimelineItem,
        position: HistoryRowPosition,
        archivedCareIds: Set<UUID>,
        now: Date,
        timeZone: TimeZone
    ) -> some View {
        let shape = UnevenRoundedRectangle(cornerRadii: position.cornerRadii, style: .continuous)
        return VStack(spacing: 0) {
            if position.showsTopDivider {
                NotebookHairlineDivider(palette: palette)
            }
            timelineItemRow(item: item, archivedCareIds: archivedCareIds, now: now, timeZone: timeZone)
        }
        .background(shape.fill(palette.surface))
        .overlay(shape.strokeBorder(palette.border, lineWidth: 1).padding(position.borderPadding))
        .clipShape(shape)
    }

    @ViewBuilder
    private func timelineItemRow(
        item: HistoryTimelineItem,
        archivedCareIds: Set<UUID>,
        now: Date,
        timeZone: TimeZone
    ) -> some View {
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
    private func rowInsets(top: CGFloat, bottom: CGFloat) -> EdgeInsets {
        let inset = NotebookSpacing.screenInset
        return EdgeInsets(top: top, leading: inset, bottom: bottom, trailing: inset)
    }

    private func sheetStyled<Content: View>(_ content: Content) -> some View {
        content
            .presentationDetents([.medium, .large])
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
        switch item {
        case .event(let event): Task { await store.deleteEvent(id: event.id) }
        case .care(let entry): Task { await store.deleteCareEntry(id: entry.id) }
        }
    }
}
