import LittleRhythmCore
import SwiftUI

/// Identifies which timer's compact `•••` sheet is presented from `HomeLiveTimerSurface`.
enum HomeLiveTimerMenuKind: String, Identifiable {
    case sleep, feed
    var id: String { rawValue }
}

/// Running Home timers directly on the scene (`CALM-UX-003`, opened by `FD #32` / `ADR-043`): no card surface,
/// the hedgehog below the timers as scenery, also while two run (Q4). With two timers the pads alone stop them.
struct HomeLiveTimerSurface: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    var room = HomeHeroRoom()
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

        if !slots.isEmpty {
            VStack(alignment: .leading, spacing: 0) {
                if let sleep = store.home.activeSleep, let feed = store.home.activeFeed, standsSideBySide {
                    HomeOpenTimerPair(
                        sleep: sleep, feed: feed, store: store, palette: palette, timeZone: timeZone, locale: locale,
                        onOpenMore: { activeMenu = $0 }, onOpenEditActiveSleep: onOpenEditActiveSleep)
                }
                ForEach(Array(slots.enumerated()), id: \.element.id) { index, slot in
                    if index > 0, !standsSideBySide {
                        NotebookHairlineDivider(palette: palette)
                            .padding(.vertical, isCompactDual ? NotebookSpacing.xs : NotebookSpacing.md)
                    }
                    timerRow(for: slot, isCompactDual: isCompactDual, useNightTonal: useNightTonal)
                }
                if HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize) {
                    sceneryHedgehog(slots: slots).frame(maxWidth: .infinity)
                        .padding(.top, NotebookSpacing.md + room.above).padding(.bottom, room.below)
                        .endsHomeShoreWords(at: .top)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, NotebookSpacing.xs)
            .accessibilityElement(children: .contain)
            .accessibilityIdentifier("home.liveTimerSurface")
            .sheet(item: $activeMenu, onDismiss: handleMenuDismiss) { menu in
                HomeLiveTimerMenuSheet(
                    kind: menu, store: store, palette: palette, timeZone: timeZone,
                    onOpenEditActiveSleep: { pendingEditActiveSleep = true }
                )
                .presentationDetents([.height(menu == .sleep ? 340 : 210), .medium])
                .presentationDragIndicator(.visible)
                .ritamSheetPresentation(palette: palette)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
            }
        }
    }

    /// Two readouts share one line at the standard sizes. Larger text needs the full width for each timer.
    private var standsSideBySide: Bool { !dynamicTypeSize.isAccessibilitySize }

    /// Scenery only: the pose never says that a sleep is logged, the running timer does (`FD #32` FL-D3).
    private func sceneryHedgehog(slots: [HomeLiveTimerSlot]) -> some View {
        let sleepDraft = slots.first?.kind == .sleep ? store.home.activeSleep : nil
        let curls = sleepDraft.map { MascotDirector.shouldCurl(sleepStartedAt: $0.startedAtUtc, now: now) } ?? false
        return HeroHedgehogSlot(
            state: sleepDraft != nil || palette.resolvedTheme == .night ? .sleeping : .idle,
            palette: palette, size: HomeOpenHeroMetrics.hedgehogSize, suppressContinuousMotion: true,
            moment: curls ? .curl : nil, momentKey: sleepDraft?.id.uuidString
        )
    }

    private func handleMenuDismiss() {
        guard pendingEditActiveSleep else { return }
        pendingEditActiveSleep = false
        onOpenEditActiveSleep()
    }

    @ViewBuilder
    private func timerRow(for slot: HomeLiveTimerSlot, isCompactDual: Bool, useNightTonal: Bool) -> some View {
        let isCentred = !isCompactDual && HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize)
        let showsReadout = !isCompactDual || !standsSideBySide
        switch slot.kind {
        case .sleep:
            if let sleepDraft = store.home.activeSleep {
                HomeActiveSleepStrip(
                    draft: sleepDraft, store: store, palette: palette, now: now, timeZone: timeZone,
                    locale: locale, isPrimary: slot.isPrimary, isCompactDual: isCompactDual,
                    isCentred: isCentred, showsReadout: showsReadout, useNightTonal: useNightTonal,
                    onOpenMore: { activeMenu = .sleep }, onOpenEditActiveSleep: onOpenEditActiveSleep
                )
            }
        case .feed:
            if let feedDraft = store.home.activeFeed {
                HomeActiveFeedStrip(
                    draft: feedDraft, store: store, palette: palette, now: now, timeZone: timeZone,
                    locale: locale, isPrimary: slot.isPrimary, isCompactDual: isCompactDual,
                    isCentred: isCentred, showsReadout: showsReadout, useNightTonal: useNightTonal,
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
