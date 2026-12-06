import LittleRhythmCore
import SwiftUI

/// Horizontal sliding-pill filter bar for Zapisi (`ADR-024` `select` + `.haptic(.selection)`).
struct HistoryFilterBar: View {
    @Binding var selectedFilter: HistoryFilter
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Namespace private var filterSelectionNamespace

    private var resolvedSelect: ResolvedMotion {
        MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
    }

    var body: some View {
        ScrollViewReader { scrollProxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: NotebookSpacing.xs) {
                    ForEach(HistoryFilter.allOrderedCases, id: \.self) { filter in
                        filterChip(filter)
                            .id(filter)
                    }
                }
                .padding(.vertical, NotebookSpacing.sm)
            }
            .accessibilityIdentifier("zapisi.filters")
            .contentMargins(.leading, NotebookSpacing.screenInset, for: .scrollContent)
            .contentMargins(.trailing, NotebookSpacing.xl, for: .scrollContent)
            .haptic(.selection, trigger: selectedFilter)
            .onAppear { scrollProxy.scrollTo(selectedFilter, anchor: .center) }
            .onChange(of: selectedFilter) { _, newFilter in
                withAnimation(resolvedSelect.animation) {
                    scrollProxy.scrollTo(newFilter, anchor: .center)
                }
            }
        }
        .background(Color.clear)
    }

    private func filterChip(_ filter: HistoryFilter) -> some View {
        let isSelected = (selectedFilter == filter)
        return Button {
            withAnimation(resolvedSelect.animation) {
                selectedFilter = (isSelected && filter != .all) ? .all : filter
            }
        } label: {
            Text(filter.title(using: l10n))
                .font(.subheadline.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? palette.onAccentText : palette.primaryText)
                .lineLimit(1)
                .fixedSize(horizontal: true, vertical: true)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background {
                    ZStack {
                        Capsule()
                            .fill(palette.surface)
                            .overlay(
                                Capsule()
                                    .strokeBorder(isSelected ? Color.clear : palette.border, lineWidth: 1)
                            )
                        if isSelected {
                            Capsule()
                                .fill(palette.accent)
                                .matchedGeometryEffect(
                                    id: reduceMotion ? filter.identifierSlug : "historyFilterPill",
                                    in: filterSelectionNamespace
                                )
                        }
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("zapisi.filter.\(filter.identifierSlug)")
    }
}

/// Calm bilingual empty-state resolver for Zapisi (all-empty, filter-empty, and private care empty).
struct HistoryEmptyStateContent: View {
    let filter: HistoryFilter
    let totalEntryCount: Int
    let l10n: L10n
    let palette: NurseryPalette
    let onOpenCareManagement: () -> Void
    let onShowAll: () -> Void
    let onGoHome: () -> Void

    var body: some View {
        if filter == .care {
            EmptyStateView(
                state: .privacy,
                title: l10n.historyEmptyCareTitle,
                message: l10n.historyEmptyCareBody,
                palette: palette,
                actionTitle: l10n.historyManageCareAction,
                secondaryActionTitle: l10n.historyShowAllFilterAction,
                action: onOpenCareManagement,
                secondaryAction: onShowAll
            )
        } else if totalEntryCount == 0 {
            EmptyStateView(
                state: .resting,
                title: l10n.historyEmptyTitle,
                message: l10n.historyEmpty,
                palette: palette,
                actionTitle: l10n.goToHomeAction,
                action: onGoHome
            )
        } else {
            EmptyStateView(
                state: .searching,
                title: l10n.historyEmptyFilteredTitle,
                message: l10n.historyEmptyFiltered,
                palette: palette,
                actionTitle: l10n.historyShowAllFilterAction,
                action: onShowAll
            )
        }
    }
}
