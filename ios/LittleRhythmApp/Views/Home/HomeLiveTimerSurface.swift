import LittleRhythmCore
import SwiftUI

/// Identifies which timer's compact `•••` sheet is presented from `HomeLiveTimerSurface`.
enum HomeLiveTimerMenuKind: String, Identifiable {
    case sleep, feed
    var id: String { rawValue }
}

/// Single calm `elevatedSurface` container hosting running Home timers (`CALM-UX-003`).
struct HomeLiveTimerSurface: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let onOpenEditActiveSleep: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var activeMenu: HomeLiveTimerMenuKind?
    @State private var pendingEditActiveSleep = false

    var body: some View {
        let slots = HomeLiveTimerOrdering.orderedSlots(
            sleepStartedAt: store.home.activeSleep?.startedAtUtc,
            feedStartedAt: store.home.activeFeed?.startedAtUtc
        )
        let isCompactDual = HomeLiveTimerOrdering.layoutDensity(for: slots).isCompactDual
        let useNightTonal = HomeLiveTimerOrdering.usesNightTonalMainButton(
            date: now, timeZone: timeZone, resolvedTheme: palette.resolvedTheme
        )

        let primaryCategory: EventKind? = slots.first.map { $0.kind == .sleep ? .sleep : .feed }

        if !slots.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(slots.enumerated()), id: \.element.id) { index, slot in
                    if index > 0 {
                        NotebookHairlineDivider(palette: palette)
                            .padding(.vertical, isCompactDual ? NotebookSpacing.xs : NotebookSpacing.md)
                    }
                    timerRow(for: slot, isCompactDual: isCompactDual, useNightTonal: useNightTonal)
                }
            }
            .padding(isCompactDual ? NotebookSpacing.sm : NotebookSpacing.md)
            .frame(maxWidth: .infinity, alignment: .leading)
            .ritamCardSurface(
                palette: palette,
                category: primaryCategory,
                cornerRadius: NotebookSpacing.heroCornerRadius
            )
            .accessibilityIdentifier("home.liveTimerSurface")
            .sheet(item: $activeMenu, onDismiss: handleMenuDismiss) { menu in
                HomeLiveTimerMenuSheet(
                    kind: menu, store: store, palette: palette, timeZone: timeZone,
                    onOpenEditActiveSleep: { pendingEditActiveSleep = true }
                )
                .presentationDetents(
                    dynamicTypeSize >= .xxLarge
                        ? [.medium, .large]
                        : [.height(menu == .sleep ? 350 : 230), .medium, .large]
                )
                .presentationDragIndicator(.visible)
                .ritamSheetPresentation(palette: palette)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
            }
        }
    }

    private func handleMenuDismiss() {
        guard pendingEditActiveSleep else { return }
        pendingEditActiveSleep = false
        onOpenEditActiveSleep()
    }

    @ViewBuilder
    private func timerRow(for slot: HomeLiveTimerSlot, isCompactDual: Bool, useNightTonal: Bool) -> some View {
        switch slot.kind {
        case .sleep:
            if let sleepDraft = store.home.activeSleep {
                HomeActiveSleepStrip(
                    draft: sleepDraft, store: store, palette: palette, now: now, timeZone: timeZone,
                    locale: locale, isPrimary: slot.isPrimary, isCompactDual: isCompactDual,
                    useNightTonal: useNightTonal,
                    onOpenMore: { activeMenu = .sleep }, onOpenEditActiveSleep: onOpenEditActiveSleep
                )
            }
        case .feed:
            if let feedDraft = store.home.activeFeed {
                HomeActiveFeedStrip(
                    draft: feedDraft, store: store, palette: palette, now: now, timeZone: timeZone,
                    locale: locale, isPrimary: slot.isPrimary, isCompactDual: isCompactDual,
                    useNightTonal: useNightTonal,
                    onOpenMore: { activeMenu = .feed }
                )
            }
        }
    }
}

extension HomeLiveTimerDigitScale {
    var textStyle: Font.TextStyle {
        switch self {
        case .large: .largeTitle
        case .medium: .title2
        case .compact: .title3
        }
    }
}
