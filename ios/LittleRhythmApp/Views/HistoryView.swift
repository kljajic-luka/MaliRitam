import LittleRhythmCore
import SwiftUI

/// Chronological history view ("Zapisi") in Calm Premium (ADR-024) day-grouped ledger style
/// with sticky day headers, sliding filter chips, visible edit/delete menu + swipe shortcut, and warm empty states.
public struct HistoryView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenCareManagement: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var editingEvent: BabyEvent?
    @State private var editingCareEntry: CareEntry?
    @State private var pendingDeleteItem: HistoryTimelineItem?
    @State private var deleteConfirmHapticCount = 0
    @State private var showCareManagementFallback = false

    public init(store: AppStore, palette: NurseryPalette, onOpenCareManagement: (() -> Void)? = nil) {
        self.store = store
        self.palette = palette
        self.onOpenCareManagement = onOpenCareManagement
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var resolvedSelect: ResolvedMotion {
        MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
    }

    private var isDeleteDialogPresented: Binding<Bool> {
        Binding(
            get: { pendingDeleteItem != nil },
            set: { if !$0 { pendingDeleteItem = nil } }
        )
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let nickname = store.preferences.optionalBabyNickname, !nickname.isEmpty {
                Text(nickname)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.top, NotebookSpacing.xs)
            }
            HistoryFilterBar(selectedFilter: $store.historyFilter, l10n: l10n, palette: palette)
            timelineList
        }
        .background(palette.background)
        .haptic(.destructiveConfirm, trigger: deleteConfirmHapticCount)
        .confirmationDialog(
            l10n.historyDeleteConfirmTitle,
            isPresented: isDeleteDialogPresented,
            titleVisibility: .visible
        ) {
            Button(l10n.deleteAction, role: .destructive) { confirmDeletePendingItem() }
            Button(l10n.cancelAction, role: .cancel) { pendingDeleteItem = nil }
        } message: {
            Text(l10n.historyDeleteConfirmMessage)
        }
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
            timeZone: timeZone
        )
        let itemIds = sections.flatMap { $0.items.map(\.id) }
        let totalEntryCount = store.history.count + store.careEntries.filter { !$0.isDeleted }.count

        return List {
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
                    onShowAll: { withAnimation(resolvedSelect.animation) { store.historyFilter = .all } }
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
        .background(palette.background)
        .motion(.appear, value: itemIds)
    }

    private func daySection(
        section: HistoryDaySection,
        archivedCareIds: Set<UUID>,
        now: Date,
        timeZone: TimeZone
    ) -> some View {
        let firstId = section.items.first?.id
        let lastId = section.items.last?.id
        return Section {
            ForEach(section.items) { item in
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
                        requestDelete(item)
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
        } header: {
            Text(SerbianFormatter.formatDayHeading(for: section.dateKey, now: now, timeZone: timeZone, locale: locale))
                .titleRounded(.subheadline, weight: .semibold)
                .foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.top, NotebookSpacing.sm)
                .padding(.bottom, NotebookSpacing.xs)
                .background(palette.background)
                .listRowInsets(EdgeInsets())
                .accessibilityAddTraits(.isHeader)
        }
        .textCase(nil)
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
                isResumable: resumable.isResumable(eventId: event.id),
                isSubmitting: store.isSubmitting,
                onResume: { Task { _ = await store.resumeRecentEvent(id: event.id) } },
                onEdit: { openEditor(for: item) },
                onRequestDelete: { requestDelete(item) }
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
                onRequestDelete: { requestDelete(item) }
            )
        }
    }

    private func rowInsets(top: CGFloat, bottom: CGFloat) -> EdgeInsets {
        let inset = NotebookSpacing.screenInset
        return EdgeInsets(top: top, leading: inset, bottom: bottom, trailing: inset)
    }

    private func sheetStyled<Content: View>(_ content: Content) -> some View {
        content
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .presentationBackground(palette.background)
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

    private func requestDelete(_ item: HistoryTimelineItem) {
        pendingDeleteItem = item
        deleteConfirmHapticCount += 1
    }

    private func confirmDeletePendingItem() {
        guard let item = pendingDeleteItem else { return }
        pendingDeleteItem = nil
        switch item {
        case .event(let event): Task { await store.deleteEvent(id: event.id) }
        case .care(let entry): Task { await store.deleteCareEntry(id: entry.id) }
        }
    }
}
