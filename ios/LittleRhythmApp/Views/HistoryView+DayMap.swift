import LittleRhythmCore
import SwiftUI

// MARK: - Day map above the list (`FL-Z1`, `FL-Z2`)

extension HistoryView {
    static let topRowId = "zapisi.careRow"

    /// At accessibility text sizes everything scrolls together, without a map.
    var pinsHeader: Bool { !dynamicTypeSize.isAccessibilitySize }

    var titleBlock: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            RitamTabHeader(
                title: l10n.tabHistory, l10n: l10n, palette: palette,
                onToggleTheme: onToggleTheme, onOpenUtility: onOpenUtility)
            if let nickname = store.preferences.optionalBabyNickname, !nickname.isEmpty {
                // On the painting: full ink for contrast, and a long name stops before the hedgehog.
                Text(nickname).font(.subheadline)
                    .foregroundStyle(pinsHeader ? palette.primaryText : palette.secondaryText)
                    .lineLimit(pinsHeader ? 1 : nil).frame(maxWidth: pinsHeader ? 145 : nil, alignment: .leading)
            }
        }
    }

    @ViewBuilder
    func pinnedHeader(sections: [HistoryDaySection], list: ScrollViewProxy) -> some View {
        titleBlock.padding(rowInsets(top: NotebookSpacing.xs, bottom: NotebookSpacing.md))
            .background { HistoryShoreScene(palette: palette).ignoresSafeArea(edges: .top) }
        HistoryFilterBar(selectedFilter: $store.historyFilter, l10n: l10n, palette: palette)
            .onChange(of: store.historyFilter) { _, _ in
                // The same day stays on the map when the new filter has it.
                showDay(at: sections.firstIndex { $0.dateKey == shownDay.dateKey } ?? 0, of: sections, list: list)
            }
    }

    /// The pinned heading of the one long section that holds every day. Inside the list, a vertical drag that starts on
    /// the map scrolls like any other.
    func dayMap(sections: [HistoryDaySection], list: ScrollViewProxy) -> some View {
        VStack(spacing: 0) {
            HistoryDayMapPanel(
                sections: sections, filter: store.historyFilter, shownDay: shownDay, l10n: l10n, palette: palette,
                now: now, timeZone: timeZone, volumeUnit: store.babyProfile.volumeUnit,
                onShowDay: { showDay(at: $0, of: sections, list: list) },
                onReveal: {
                    // The list takes a row under the map for a visible one, and by itself would leave it there.
                    let isUnderMap = shownDay.rowTops[$0.id, default: .infinity] < shownDay.listTop
                    list.scrollTo(HistoryTimelineItem.event($0).id, anchor: isUnderMap ? .top : nil)
                })
            NotebookHairlineDivider(palette: palette)
        }
        .ritamCanvasBackground(palette: palette)
        .textCase(nil)
        .onGlobalFrame { shownDay.listTop = $0.maxY }
        .onChange(of: sections.first?.dateKey, initial: true) { old, newest in
            shownDay.newestKey = newest
            guard let old, let newest, newest > old, shownDay.dateKey == nil, let pickedId = shownDay.pickedId else {
                return
            }
            let isOnNewest = sections.first?.items.contains { $0.event?.id == pickedId } == true
            if !isOnNewest { shownDay.pickedId = nil }
        }
        .listRowInsets(EdgeInsets())  // Last, or the list keeps its own margins around the heading.
    }

    private func showDay(at index: Int, of sections: [HistoryDaySection], list: ScrollViewProxy) {
        let older = index > 0 ? sections[index].dateKey : nil
        shownDay.show(older)
        list.scrollTo(older ?? Self.topRowId, anchor: .top)
    }

    /// Under the map the newest day needs no heading and older ones a plain date: the map names the day in view.
    @ViewBuilder
    func mappedDay(_ section: HistoryDaySection, newest: String, archivedCareIds: Set<UUID>) -> some View {
        if section.id != newest {
            Text(dayTitle(section))
                .titleRounded(.subheadline, weight: .semibold).foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("zapisi.list.day")
                .showsDayAtTop(section.dateKey, in: shownDay)
                .plainRow(rowInsets(top: NotebookSpacing.sm, bottom: NotebookSpacing.xs))
                .id(section.dateKey)
        }
        dayRows(section, archivedCareIds: archivedCareIds)
    }
}

extension View {
    /// The row under the map decides which day it shows; `nil` is the top of the list.
    func showsDayAtTop(_ dateKey: String?, in shownDay: HistoryShownDay) -> some View {
        onGlobalFrame { shownDay.rowMoved(to: $0, of: dateKey) }
    }

    /// Rows of a List know no named space of the views around it, so the list and its rows meet in the global one.
    func onGlobalFrame(_ action: @escaping (CGRect) -> Void) -> some View {
        onGeometryChange(for: CGRect.self, of: { $0.frame(in: .global) }, action: action)
    }

    func plainRow(_ insets: EdgeInsets) -> some View {
        listRowInsets(insets).listRowSeparator(.hidden).listRowBackground(Color.clear)
    }
}
