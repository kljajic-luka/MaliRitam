import LittleRhythmCore
import SwiftUI

@MainActor private enum HomeLaunchAppearanceState { static var hasAnimatedFirstAppear = false }

/// Build #1 Home screen (`ADR-034`, Spec §6.1): header with moon/sun override, unified Hero card + Morning Bubble,
/// Danas 3 soft tiles, Last entries + `"Svi zapisi"`, companions, and pinned 76 pt thumb-zone pads.
/// Bedside layout (`ADR-042`, spec §3): by day a calm space leaves `Poslednji zapisi` peeking above the pads;
/// the bare Night Home shows header, hero, Zajedno banner, `Prikaži sve` and the pads.
public struct HomeView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let isCaptureSheetOpen: Bool
    /// Any sheet of the app, also Import and Settings. The greeting waits behind none of them.
    let isSheetOpen: Bool
    let onOpenCapture: (CaptureSheetKind) -> Void
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onToggleTheme: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.prefersStillness) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var hasAppeared = HomeLaunchAppearanceState.hasAnimatedFirstAppear
    @State private var isOptionalCareExpanded = false
    @State private var duplicateConfirmItem: CareItem?
    @State private var customCareLogItem: CareItem?
    @State private var showCustomTummySheet = false
    @State private var isPlayingFirstLogSettle = false
    /// Screen state only: resets when the tab leaves Home, on background, and when night ends.
    @State private var isNightContentRevealed = false
    @State private var visibleHeight: CGFloat = 0
    /// Lower edges of the totals (Day) and of the night link as if the hedgehog had no extra room, so the room that is
    /// computed from them never chases itself.
    @State private var danasBase: CGFloat = 0
    @State private var nightLinkBase: CGFloat = 0
    /// Top of the entries: `x` in the scrolling content, `y` in the visible area.
    @State private var entriesTop: CGPoint?
    @State private var headerMaxY: CGFloat = 0
    @State private var padController = HomeBedsidePadController()

    public init(
        store: AppStore, palette: NurseryPalette, isCaptureSheetOpen: Bool = false,
        isSheetOpen: Bool = false,
        onOpenCapture: @escaping (CaptureSheetKind) -> Void,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in },
        onToggleTheme: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.isCaptureSheetOpen = isCaptureSheetOpen
        self.isSheetOpen = isSheetOpen
        self.onOpenCapture = onOpenCapture
        self.onOpenUtility = onOpenUtility
        self.onToggleTheme = onToggleTheme
    }

    private var l10n: L10n { store.l10n }
    private var hasActiveTimer: Bool { store.home.activeSleep != nil || store.home.activeFeed != nil }
    private var isFirstRunEmptyHome: Bool {
        !hasActiveTimer && store.homeDanasSummary.isEmpty && store.history.allSatisfy(\.isDeleted)
    }
    private var undoRotorActionTitle: String {
        store.undoBanner.map(l10n.undoBannerActionTitle(for:)) ?? l10n.undoCreatedAction
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 60.0)) { _ in scrollContent(now: store.currentNow) }
            .accessibilityAction(named: Text(undoRotorActionTitle)) {
                guard store.undoBanner != nil else { return }
                Task { await store.performUndo() }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .background { isNightContentRevealed = false }
            }
            .onChange(of: store.selectedTab) { _, tab in
                if tab != .home { isNightContentRevealed = false }
            }
            .onAppear {
                guard !hasAppeared else { return }
                HomeLaunchAppearanceState.hasAnimatedFirstAppear = true
                hasAppeared = true
            }
            .modifier(
                HomeGreetingLifecycle(
                    store: store, palette: palette, controller: padController,
                    isSheetOpen: isSheetOpen || duplicateConfirmItem != nil || customCareLogItem != nil
                        || showCustomTummySheet)
            )
            .modifier(
                HomeBedsideTrayLifecycle(
                    controller: padController, store: store, isCaptureSheetOpen: isCaptureSheetOpen)
            )
            .modifier(
                HomeFirstLogSettleModifier(
                    store: store, isCaptureSheetOpen: isCaptureSheetOpen, isPlaying: $isPlayingFirstLogSettle
                )
            )
            .confirmationDialog(
                l10n.careDuplicateConfirmTitle,
                isPresented: Binding(
                    get: { duplicateConfirmItem != nil }, set: { if !$0 { duplicateConfirmItem = nil } }),
                titleVisibility: .visible
            ) {
                if let item = duplicateConfirmItem {
                    Button(l10n.careDuplicateConfirmAction) {
                        Task {
                            _ = await store.logCareEntry(itemId: item.id, offset: .now, bypassDuplicateGuard: true)
                            duplicateConfirmItem = nil
                        }
                    }
                }
                Button(l10n.cancelAction, role: .cancel) { duplicateConfirmItem = nil }
            } message: {
                Text(l10n.careDuplicateConfirmBody)
            }
            .sheet(item: $customCareLogItem) { item in
                styledModalSheet(CareQuickCustomLogSheet(item: item, store: store, palette: palette))
            }
            .sheet(isPresented: $showCustomTummySheet) {
                styledModalSheet(TummyTimeCustomLogSheet(store: store, palette: palette))
            }
            .stillAtNight(palette: palette, clock: store.clock)
    }

    private func styledModalSheet<Content: View>(_ content: Content) -> some View {
        content.presentationDetents([.medium, .large]).presentationDragIndicator(.visible)
            .ritamSheetPresentation(palette: palette).tint(palette.accent)
            .keyboardDismissible(doneTitle: l10n.doneAction)
            .hapticsEnabled(store.preferences.hapticsEnabled).motionClock(store.clock)
    }

    private func scrollContent(now: Date) -> some View {
        let timeZone = store.currentTimeZone
        let locale = store.preferences.preferredLocale
        let summary = store.homeDanasSummary
        let morningSummary = store.morningSummary(resolvedTheme: palette.resolvedTheme)
        let isBareNight = BedsideNightLayoutRule.showsBareNightHome(
            resolvedTheme: palette.resolvedTheme, date: now, timeZone: timeZone)
        return ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                header(chip: ageChipLabel(now: now, timeZone: timeZone, locale: locale))
                if isFirstRunEmptyHome {
                    if store.hasZajednoHomeBanner {
                        ZajednoHomeBanner(store: store, palette: palette, timeZone: timeZone)
                            .transition(.opacity)
                    }
                    HomeEmptyState(l10n: l10n, palette: palette, visibleHeight: visibleHeight) {
                        onOpenUtility(.historyImport)
                    }
                    .homeAppearStagger(index: 0, isVisible: hasAppeared)
                    .transition(.identity)  // One hedgehog on the shore, never two.
                } else {
                    populatedHomeContent(
                        summary: summary, morningSummary: morningSummary, isBareNight: isBareNight,
                        now: now, timeZone: timeZone
                    )
                }
            }
            .motion(.select, value: store.hasZajednoHomeBanner)
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs).padding(.bottom, NotebookSpacing.lg)
            .homeShoreBackground(palette: palette)
            .coordinateSpace(name: HomeBedsideCalmSpace.contentSpace)
        }
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.height  // already excludes the pinned pads' safe-area inset
        } action: {
            visibleHeight = $0
        }
        .onChange(of: isBareNight) { _, bare in
            if !bare { isNightContentRevealed = false }
        }
        .ritamCanvasBackground(palette: palette)
        .preference(key: HomePillRestKey.self, value: pillRest(room: heroRoom(isBareNight: isBareNight)))
        .overlay {
            HomeBedsideTrayScrim(controller: padController, palette: palette) {
                padController.close(.resolve(reduceMotion: reduceMotion, clock: store.clock))
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { pinnedLogPads }
    }

    @ViewBuilder
    private func populatedHomeContent(
        summary: HomeDanasSummary, morningSummary: MorningSummary?, isBareNight: Bool,
        now: Date, timeZone: TimeZone
    ) -> some View {
        let locale = store.preferences.preferredLocale
        let room = heroRoom(isBareNight: isBareNight)
        HomeHeroSection(
            store: store, palette: palette, summary: summary, morningSummary: morningSummary, room: room, now: now,
            isSettlingFirstLog: isPlayingFirstLogSettle, onEditActiveSleep: { onOpenCapture(.editActiveSleep) }
        )
        .homeAppearStagger(index: 0, isVisible: hasAppeared)
        .transition(.identity).animation(nil, value: isNightContentRevealed)  // The night scene never slides.
        if store.hasZajednoHomeBanner {
            ZajednoHomeBanner(store: store, palette: palette, timeZone: timeZone)
                .transition(.opacity)
                .homeAppearStagger(index: 0, isVisible: hasAppeared)
        }
        if dynamicTypeSize >= .accessibility3, store.shouldShowFeedPadHint {
            HomeFeedPadHintStrip(l10n: l10n, palette: palette) {
                Task { await store.markFeedPadHintSeen() }
            }
        }
        if isBareNight {
            HomeNightShowAllLink(
                isRevealed: isNightContentRevealed, isUnderPill: room.below > 0 && store.undoBanner != nil,
                l10n: l10n, palette: palette, onToggle: toggleNightContent
            )
            .homeContentMaxY { nightLinkBase = $0 - room.total }
        }
        if !isBareNight || isNightContentRevealed {
            HomeDanasBlock(summary: summary, l10n: l10n, palette: palette)
                .homeAppearStagger(index: 1, isVisible: hasAppeared)
                .homeContentMaxY { danasBase = $0 - room.total }
                .transition(.opacity)
            HomeRecentEntriesSection(
                store: store, palette: palette, now: now, timeZone: timeZone, locale: locale
            )
            .homeEntriesTop { entriesTop = $0 }
            .padding(.top, usesCalmSpace(isBareNight: isBareNight) ? calmSpaceHeight - room.total : 0)
            .homeAppearStagger(index: 2, isVisible: hasAppeared)
            .transition(.opacity)
            WeeklyChangeHomeSlot(store: store, palette: palette, now: now, timeZone: timeZone)
            NotebookHairlineDivider(palette: palette).padding(.vertical, NotebookSpacing.xs)
                .homeAppearStagger(index: 3, isVisible: hasAppeared)
                .transition(.opacity)
            HomeCompanionSections(
                store: store, palette: palette, now: now, timeZone: timeZone, locale: locale,
                isOptionalCareExpanded: $isOptionalCareExpanded, onOpenUtility: onOpenUtility,
                onDuplicateCareItem: { duplicateConfirmItem = $0 }, onCustomCareLog: { customCareLogItem = $0 },
                onCustomTummyTime: { showCustomTummySheet = true }
            )
            .homeAppearStagger(index: 4, isVisible: hasAppeared)
            .transition(.opacity)
        }
    }

    /// The Day first screen keeps its calm space below AX3 only (spec §3); the bare night never uses it.
    private func usesCalmSpace(isBareNight: Bool) -> Bool {
        !isBareNight && dynamicTypeSize < .accessibility3
    }

    private var calmSpaceHeight: CGFloat {
        HomeBedsideCalmSpace.height(
            visibleHeight: visibleHeight, danasMaxY: danasBase, stackSpacing: NotebookSpacing.lg)
    }

    /// Still night (Q18): the link moves at once, the content fades in (0.16 s) and leaves at once. Nothing slides.
    private func toggleNightContent() {
        withAnimation(isNightContentRevealed ? nil : .easeInOut(duration: 0.16)) { isNightContentRevealed.toggle() }
    }

    private var pinnedLogPads: some View {
        HomeBedsidePadDock(
            // A stacked tray keeps the header row free: its menu is drawn above any overlay.
            store: store, controller: padController, palette: palette, availableHeight: visibleHeight - headerMaxY,
            showFeedPadHint: !isFirstRunEmptyHome && dynamicTypeSize < .accessibility3 && store.shouldShowFeedPadHint,
            onOpenCapture: onOpenCapture
        )
    }
}

extension HomeView {
    /// The free height above the pads, shared around the hedgehog. Large text needs all of it.
    private func heroRoom(isBareNight: Bool) -> HomeHeroRoom {
        guard HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize), visibleHeight > 0 else { return HomeHeroRoom() }
        guard isBareNight else { return .day(free: danasBase > 0 ? calmSpaceHeight : 0) }
        let room = HomeHeroRoom.night(free: nightLinkBase > 0 ? visibleHeight - nightLinkBase - NotebookSpacing.xs : 0)
        // Opened, the hedgehog keeps its place on the shore; only the room under it goes to the content.
        return isNightContentRevealed ? HomeHeroRoom(above: room.above) : room
    }

    /// The pill rests in the calm space above the entries when there is room, else on a paper strip (`FD #32` Q3).
    private func pillRest(room: HomeHeroRoom) -> HomePillRest {
        guard let entriesTop, danasBase > 0 else { return .unmanaged }
        return HomePillRoom.rest(
            gap: entriesTop.x - danasBase - room.total, entriesTop: entriesTop.y, visibleHeight: visibleHeight)
    }

    /// The language button lives on the empty Home only; Settings keeps the switch afterwards.
    private var languageSwitch: ((AppLocale) -> Void)? {
        guard isFirstRunEmptyHome else { return nil }
        return { locale in Task { _ = await store.updatePreferences { $0.preferredLocale = locale } } }
    }

    /// Measures where the header ends so a stacked tray stops below it.
    private func header(chip: String?) -> some View {
        RitamTabHeader(
            title: headerTitle, subtitleChip: chip, onSwitchLanguage: languageSwitch,
            l10n: l10n, palette: palette,
            onToggleTheme: onToggleTheme, onOpenUtility: onOpenUtility
        )
        .homeContentMaxY { headerMaxY = $0 }
    }
}
