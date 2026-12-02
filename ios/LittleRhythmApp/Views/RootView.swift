import LittleRhythmCore
import SwiftUI

public enum CaptureSheetKind: String, Identifiable {
    case feed, diaper, sleep, editActiveSleep
    public var id: String { rawValue }
}

public enum UtilitySheetKind: String, Identifiable {
    case handoff, checkup, postcard, settings, careManagement, backupImport, feedback
    public var id: String { rawValue }
}

/// Top-level app container resolving theme, onboarding gate, 4 opacity-crossfaded tabs with floating pill bar,
/// floating Undo capsule above Home pads, calm daytime StoreKit review trigger, and App Switcher privacy shield.
public struct RootView: View {
    @Bindable var store: AppStore
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var activeCaptureSheet: CaptureSheetKind?
    @State private var captureSheetDetent: PresentationDetent = .large
    @State private var activeUtilitySheet: UtilitySheetKind?
    @State private var pendingUtilitySheet: UtilitySheetKind?
    @State private var isRhythmSegmentsSheetPresented: Bool = false
    @State private var homePinnedDockHeight: CGFloat = 0
    @State private var unforcedSystemIsDark: Bool?

    public init(store: AppStore) { self.store = store }

    private var effectiveSystemIsDark: Bool { unforcedSystemIsDark ?? (systemColorScheme == .dark) }
    private var resolvedTheme: ResolvedTheme { store.resolvedTheme(systemIsDark: effectiveSystemIsDark) }
    private var palette: NurseryPalette { NurseryPalette.palette(for: resolvedTheme) }
    private var l10n: L10n { store.l10n }
    private var forcedColorScheme: ColorScheme? {
        let hasOverride = store.preferences.quickThemeOverride?.isActive(at: store.currentNow) == true
        if hasOverride || store.preferences.themePreference != .system { return palette.colorScheme }
        return (resolvedTheme == .night && !effectiveSystemIsDark) ? .dark : nil
    }
    private var undoBottomClearance: CGFloat {
        (store.selectedTab == .home ? homePinnedDockHeight : 0) + NotebookSpacing.sm
    }
    private var hasOpenSheet: Bool {
        activeCaptureSheet != nil || activeUtilitySheet != nil || isRhythmSegmentsSheetPresented
    }
    private var trailingToolbarPlacement: ToolbarItemPlacement {
        #if os(iOS)
        return .topBarTrailing
        #else
        return .automatic
        #endif
    }

    public var body: some View {
        ZStack {
            palette.background.ignoresSafeArea().ritamPaperGrain(palette: palette)
            if store.isStorageUnavailable {
                StorageUnavailableView(store: store, palette: palette)
            } else if !store.isBootstrapped {
                VStack(spacing: NotebookSpacing.md) {
                    MascotView(state: .resting, palette: palette, size: 96)
                    Text(l10n.appName).titleRounded(.subheadline, weight: .semibold)
                        .foregroundStyle(palette.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityElement(children: .combine)
            } else if !store.preferences.hasCompletedOnboarding {
                OnboardingView(store: store, palette: palette)
            } else {
                mainShell
            }
            if store.isPrivacyShieldActive { privacyShieldOverlay }
        }
        .preferredColorScheme(forcedColorScheme).tint(palette.accent)
        .onAppear { syncUnforcedSystemScheme(systemColorScheme) }
        .onChange(of: systemColorScheme) { _, next in syncUnforcedSystemScheme(next) }
        .task {
            NurseryHaptics.shared.configure(clock: store.clock)
            await store.bootstrap()
            NurseryHaptics.shared.prewarm(enabled: store.preferences.hapticsEnabled)
        }
        .onChange(of: store.isStorageUnavailable) { _, unavailable in
            guard unavailable else { return }
            (activeCaptureSheet, activeUtilitySheet, pendingUtilitySheet) = (nil, nil, nil)
            isRhythmSegmentsSheetPresented = false
        }
        .onChange(of: scenePhase) { _, newPhase in
            store.isPrivacyShieldActive = (newPhase != .active)
            if newPhase == .active {
                syncUnforcedSystemScheme(systemColorScheme)
                NurseryHaptics.shared.configure(clock: store.clock)
                NurseryHaptics.shared.prewarm(enabled: store.preferences.hapticsEnabled)
                store.resumeUndoTimer()
                Task { await store.reloadAll() }
            } else {
                store.pauseUndoTimer()
                if newPhase == .background { DatabaseLocator.purgeTemporaryExportFiles() }
            }
        }
        .onChange(of: store.selectedTab) { _, nextTab in store.recordTabVisit(nextTab) }
        .onChange(of: activeUtilitySheet) { _, nextSheet in store.recordUtilitySheetVisit(nextSheet) }
        .onReceive(NotificationCenter.default.publisher(for: .littleRhythmStoreDidMutate)) { _ in
            Task { await store.reloadAll() }
        }
        .sheet(item: $activeCaptureSheet) { sheet in
            styledSheet(captureSheetContent(for: sheet))
                .presentationDetents([.medium, .large], selection: $captureSheetDetent)
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $activeUtilitySheet, onDismiss: handleUtilitySheetDismiss) { sheet in
            styledSheet(utilitySheetContent(for: sheet))
        }
        .calmDaytimeReviewPrompt(store: store, hasOpenSheet: hasOpenSheet)
        .hapticsEnabled(store.preferences.hapticsEnabled).motionClock(store.clock)
    }

    private var mainShell: some View {
        let tabTransition = MotionResolver.resolveTabContentTransition(reduceMotion: reduceMotion, clock: store.clock)
        let contentTransition: AnyTransition =
            tabTransition.isAsymmetric
            ? .asymmetric(
                insertion: .opacity.animation(
                    .easeOut(duration: tabTransition.incomingDurationSeconds)
                        .delay(tabTransition.incomingDelaySeconds)),
                removal: .opacity.animation(.easeOut(duration: tabTransition.outgoingDurationSeconds))
            ) : .opacity
        return RitamFloatingChromeContainer {
            VStack(spacing: 0) {
                selectedTabView
                    .id(store.selectedTab).transition(contentTransition)
                    .animation(.easeOut(duration: tabTransition.totalDurationSeconds), value: store.selectedTab)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onPreferenceChange(HomePinnedDockHeightKey.self) { homePinnedDockHeight = $0 }
                    .overlay(alignment: .bottom) {
                        UndoToastHost(store: store, palette: palette, bottomClearanceOverride: undoBottomClearance)
                    }

                RitamFloatingTabBar(selectedTab: $store.selectedTab, l10n: l10n, palette: palette)
            }
        }
        .haptic(.tabChange, trigger: store.selectedTab)
    }

    private var selectedTabView: some View {
        NavigationStack {
            switch store.selectedTab {
            case .home:
                homeNavigationChrome {
                    HomeView(
                        store: store, palette: palette, isCaptureSheetOpen: activeCaptureSheet != nil,
                        onOpenCapture: openCapture, onOpenUtility: openUtility, onToggleTheme: toggleQuickTheme
                    )
                }
            case .rhythm:
                notebookNavigationChrome(title: l10n.tabRhythm) {
                    RitamView(store: store, palette: palette) { isRhythmSegmentsSheetPresented = $0 }
                }
            case .science:
                notebookNavigationChrome(title: l10n.tabScience) { NaukaView(store: store, palette: palette) }
            case .history:
                notebookNavigationChrome(title: l10n.tabHistory) {
                    HistoryView(store: store, palette: palette) { openUtility(.careManagement) }
                }
            }
        }
    }
}

extension RootView {
    private func styledSheet<Content: View>(_ content: Content) -> some View {
        content.ritamSheetPresentation(palette: palette).tint(palette.accent)
            .hapticsEnabled(store.preferences.hapticsEnabled).motionClock(store.clock)
    }

    @ViewBuilder
    private func captureSheetContent(for sheet: CaptureSheetKind) -> some View {
        switch sheet {
        case .feed: FeedCaptureSheet(store: store, palette: palette)
        case .diaper: DiaperCaptureSheet(store: store, palette: palette)
        case .sleep: SleepCaptureSheet(store: store, palette: palette, editingActiveSleep: false)
        case .editActiveSleep: EditActiveSleepSheet(store: store, palette: palette)
        }
    }

    @ViewBuilder
    private func utilitySheetContent(for sheet: UtilitySheetKind) -> some View {
        switch sheet {
        case .handoff: ShiftHandoffSheet(store: store, palette: palette)
        case .checkup: CheckupSheet(store: store, palette: palette)
        case .postcard: FamilyPostcardSheet(store: store, palette: palette)
        case .settings:
            SettingsSheet(
                store: store, palette: palette,
                onOpenBackupImport: { switchUtilitySheet(to: .backupImport) },
                onOpenPostcard: { switchUtilitySheet(to: .postcard) },
                onOpenFeedback: { switchUtilitySheet(to: .feedback) }
            )
        case .careManagement: CareItemsManagementSheet(store: store, palette: palette)
        case .backupImport: BackupImportSheet(store: store, palette: palette)
        case .feedback: FeedbackSheet(store: store, palette: palette)
        }
    }

    @ViewBuilder
    private var inlineErrorBanner: some View {
        if let errorMessage = store.lastErrorMessage {
            InlineErrorBanner(message: errorMessage, closeTitle: l10n.closeAction, palette: palette) {
                store.dismissError()
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs).padding(.bottom, NotebookSpacing.xxs)
            .background(palette.background)
        }
    }

    @ViewBuilder
    private func homeNavigationChrome<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        let base = VStack(spacing: 0) {
            inlineErrorBanner
            content()
        }
        #if os(iOS)
        base.toolbar(.hidden, for: .navigationBar)
        #else
        base
        #endif
    }

    @ViewBuilder
    private func notebookNavigationChrome<Content: View>(
        title: String, @ViewBuilder content: () -> Content
    ) -> some View {
        let base = VStack(spacing: 0) {
            inlineErrorBanner
            content()
        }
        .navigationTitle(title)
        .toolbar { ToolbarItemGroup(placement: trailingToolbarPlacement) { trailingToolbarItems } }
        #if os(iOS)
        base.navigationBarTitleDisplayMode(.large)
            .toolbarBackground(palette.background, for: .navigationBar)
        #else
        base
        #endif
    }

    @ViewBuilder
    private var trailingToolbarItems: some View {
        if !dynamicTypeSize.isAccessibilitySize {
            Button {
                openUtility(.handoff)
            } label: {
                Text(l10n.screenHandoffTitle).font(.subheadline.weight(.medium)).foregroundStyle(palette.primaryText)
                    .lineLimit(1).frame(minWidth: 44, minHeight: 44)
            }
        }
        Menu {
            if dynamicTypeSize.isAccessibilitySize {
                Button(l10n.screenHandoffTitle, systemImage: "arrow.left.arrow.right") { openUtility(.handoff) }
            }
            Button(l10n.screenCheckupTitle, systemImage: "doc.text") { openUtility(.checkup) }
            Button(l10n.screenPostcardTitle, systemImage: "envelope.open") { openUtility(.postcard) }
            Divider()
            Button(
                resolvedTheme == .night ? l10n.themeDayName : l10n.themeNightName,
                systemImage: resolvedTheme == .night ? "sun.max" : "moon"
            ) {
                toggleQuickTheme()
            }
        } label: {
            toolbarIcon("ellipsis.circle")
        }
        .accessibilityLabel(l10n.moreMenuTitle)
        Button {
            openUtility(.settings)
        } label: {
            toolbarIcon("gearshape")
        }
        .accessibilityLabel(l10n.screenSettingsTitle)
    }

    private func toggleQuickTheme() { Task { await store.cycleQuickTheme(systemIsDark: effectiveSystemIsDark) } }

    private func syncUnforcedSystemScheme(_ scheme: ColorScheme) {
        if forcedColorScheme == nil { unforcedSystemIsDark = (scheme == .dark) }
    }

    private func toolbarIcon(_ systemName: String) -> some View {
        Image(systemName: systemName).font(.body.weight(.regular)).foregroundStyle(palette.primaryText)
            .frame(width: 44, height: 44).accessibilityHidden(true)
    }

    private func openCapture(_ kind: CaptureSheetKind) {
        store.dismissError()
        (captureSheetDetent, activeCaptureSheet) = (.large, kind)
    }

    private func prepareUtility(_ utility: UtilitySheetKind) {
        store.dismissError()
        if utility == .postcard { (store.pendingPostcardDay, store.pendingPostcardFormat) = (nil, .text) }
    }

    private func openUtility(_ utility: UtilitySheetKind) {
        prepareUtility(utility)
        activeUtilitySheet = utility
    }

    private func handleUtilitySheetDismiss() {
        guard let next = pendingUtilitySheet else { return }
        (pendingUtilitySheet, activeUtilitySheet) = (nil, next)
    }

    private func switchUtilitySheet(to next: UtilitySheetKind) {
        prepareUtility(next)
        if activeUtilitySheet == nil {
            activeUtilitySheet = next
        } else {
            (pendingUtilitySheet, activeUtilitySheet) = (next, nil)
        }
    }

    private var privacyShieldOverlay: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "moon.stars").font(.title2.weight(.regular)).symbolRenderingMode(.hierarchical)
                    .imageScale(.large).foregroundStyle(palette.accent).accessibilityHidden(true)
                Text(l10n.appName).titleRounded(.title2).foregroundStyle(palette.primaryText)
                Text(l10n.privacyShieldSubtitle).font(.subheadline).foregroundStyle(palette.secondaryText)
            }
            .padding(NotebookSpacing.lg)
        }
        .accessibilityElement(children: .combine)
    }
}
