import LittleRhythmCore
import SwiftUI

/// Chronological history view ("Zapisi") in Quiet Bedside Notebook ledger style
/// with day grouping, category filtering, private care records, visible Edit/Delete actions, and Undo.
public struct HistoryView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenCareManagement: (() -> Void)?

    @State private var editingEvent: BabyEvent?
    @State private var editingCareEntry: CareEntry?
    @State private var showCareManagementFallback = false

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
        VStack(alignment: .leading, spacing: 0) {
            if let nickname = store.preferences.optionalBabyNickname, !nickname.isEmpty {
                Text(nickname)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.top, NotebookSpacing.xs)
            }

            filterBar
            timelineScrollView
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

    private var timelineScrollView: some View {
        let now = store.currentNow
        let tz = store.currentTimeZone
        let archivedCareIds = Set(store.archivedCareItems.map(\.id))
        let sections = HistoryTimelineBuilder.buildDaySections(
            filter: store.historyFilter,
            filteredEvents: store.filteredEventsForHistory,
            careEntries: store.careEntries,
            timeZone: tz
        )

        return ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                HistoryCareManagementRow(
                    title: l10n.careSectionTitle,
                    actionLabel: pick("Upravljaj negom", "Manage care"),
                    palette: palette
                ) {
                    if let onOpenCareManagement {
                        onOpenCareManagement()
                    } else {
                        showCareManagementFallback = true
                    }
                }

                if sections.isEmpty {
                    emptyStateView
                } else {
                    ForEach(sections) { section in
                        daySectionView(
                            section: section,
                            archivedCareIds: archivedCareIds,
                            now: now,
                            tz: tz
                        )
                    }
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
    }

    private func daySectionView(
        section: HistoryDaySection,
        archivedCareIds: Set<UUID>,
        now: Date,
        tz: TimeZone
    ) -> some View {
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
                    timelineItemRow(item: item, archivedCareIds: archivedCareIds, now: now, tz: tz)
                }
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    @ViewBuilder
    private func timelineItemRow(
        item: HistoryTimelineItem,
        archivedCareIds: Set<UUID>,
        now: Date,
        tz: TimeZone
    ) -> some View {
        switch item {
        case .event(let event):
            HistoryEventRow(
                event: event,
                now: now,
                timeZone: tz,
                locale: locale,
                volumeUnit: store.babyProfile.volumeUnit,
                l10n: l10n,
                palette: palette,
                onEdit: {
                    store.dismissError()
                    editingEvent = event
                },
                onDelete: {
                    Task { await store.deleteEvent(id: event.id) }
                }
            )
        case .care(let entry):
            HistoryCareRow(
                entry: entry,
                isArchivedItem: archivedCareIds.contains(entry.itemId),
                now: now,
                timeZone: tz,
                locale: locale,
                l10n: l10n,
                palette: palette,
                onEdit: {
                    store.dismissError()
                    editingCareEntry = entry
                },
                onDelete: {
                    Task { await store.deleteCareEntry(id: entry.id) }
                }
            )
        }
    }

    // MARK: - Filter Bar & Empty State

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
}
