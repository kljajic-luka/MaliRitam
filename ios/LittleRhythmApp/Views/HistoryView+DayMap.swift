import LittleRhythmCore
import SwiftUI

// MARK: - Day map above the list (`FL-Z1`)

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
                Text(nickname).font(.subheadline).foregroundStyle(palette.secondaryText)
            }
        }
    }

    @ViewBuilder
    func pinnedHeader(sections: [HistoryDaySection], showsMap: Bool, list: ScrollViewProxy) -> some View {
        titleBlock.padding(rowInsets(top: NotebookSpacing.xs, bottom: NotebookSpacing.xxs))
        HistoryFilterBar(selectedFilter: $store.historyFilter, l10n: l10n, palette: palette)
            .onChange(of: store.historyFilter) { _, _ in
                // The same day stays on the map when the new filter has it.
                showDay(at: sections.firstIndex { $0.dateKey == shownDay.dateKey } ?? 0, of: sections, list: list)
            }
        if showsMap {
            HistoryDayMapPanel(
                sections: sections, filter: store.historyFilter, shownDay: shownDay, l10n: l10n, palette: palette,
                now: now, timeZone: timeZone,
                onShowDay: { showDay(at: $0, of: sections, list: list) })
            NotebookHairlineDivider(palette: palette)
        }
    }

    private func showDay(at index: Int, of sections: [HistoryDaySection], list: ScrollViewProxy) {
        let older = index > 0 ? sections[index].dateKey : nil
        shownDay.show(older)
        list.scrollTo(older ?? Self.topRowId, anchor: .top)
    }

    /// Under the map the newest day needs no heading and older ones a plain date: the map names the day in view.
    @ViewBuilder
    func mappedDay(_ section: HistoryDaySection, isNewest: Bool, archivedCareIds: Set<UUID>) -> some View {
        if !isNewest {
            Text(dayTitle(section))
                .titleRounded(.subheadline, weight: .semibold).foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityAddTraits(.isHeader).accessibilityIdentifier("zapisi.list.day")
                .showsDayAtTop(section.dateKey, in: shownDay)
                .plainRow(rowInsets(top: NotebookSpacing.sm, bottom: NotebookSpacing.xs))
                .id(section.dateKey)
        }
        dayRows(section, isNewest: isNewest, archivedCareIds: archivedCareIds)
    }
}

extension View {
    /// The row under the top edge of the list decides which day the map shows; `nil` is the newest one.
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
