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

/// Top-level app container resolving theme, onboarding gate, 4 native navigation tabs,
/// floating Undo capsule, calm daytime StoreKit review trigger, and the App Switcher privacy shield.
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
    @State private var tabBounceCounts: [MainTab: Int] = [:]

    public init(store: AppStore) { self.store = store }

    private var resolvedTheme: ResolvedTheme { store.resolvedTheme(systemIsDark: systemColorScheme == .dark) }
    private var palette: NurseryPalette { NurseryPalette.palette(for: resolvedTheme) }
    private var l10n: L10n { store.l10n }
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
            palette.background.ignoresSafeArea()
            if store.isStorageUnavailable {
                StorageUnavailableView(store: store, palette: palette)
            } else if !store.isBootstrapped {
                VStack(spacing: NotebookSpacing.md) {
                    MascotView(state: .resting, palette: palette, size: 96)
                    Text(l10n.appName).titleRounded(.subheadline, weight: .semibold).foregroundStyle(
                        palette.secondaryText)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity).accessibilityElement(children: .combine)
            } else if !store.preferences.hasCompletedOnboarding {
                OnboardingView(store: store, palette: palette)
            } else {
                mainShell
            }
            if store.isPrivacyShieldActive { privacyShieldOverlay }
        }
        .preferredColorScheme(palette.colorScheme).tint(palette.accent)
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
                NurseryHaptics.shared.configure(clock: store.clock)
                NurseryHaptics.shared.prewarm(enabled: store.preferences.hapticsEnabled)
                store.resumeUndoTimer()
                Task { await store.reloadAll() }
            } else {
                store.pauseUndoTimer()
                if newPhase == .background { DatabaseLocator.purgeTemporaryExportFiles() }
            }
        }
        .onChange(of: store.selectedTab) { _, nextTab in
            store.recordTabVisit(nextTab)
            if !reduceMotion { tabBounceCounts[nextTab, default: 0] += 1 }
        }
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
        TabView(selection: $store.selectedTab) {
            notebookTab(.home, nav: l10n.appName, title: l10n.tabHome, symbol: "house") {
                HomeView(
                    store: store, palette: palette, isCaptureSheetOpen: activeCaptureSheet != nil,
                    onOpenCapture: openCapture, onOpenUtility: openUtility)
            }
            notebookTab(.rhythm, title: l10n.tabRhythm, symbol: "clock") {
                RitamView(store: store, palette: palette) { isRhythmSegmentsSheetPresented = $0 }
            }
            notebookTab(.science, title: l10n.tabScience, symbol: "book") {
                NaukaView(store: store, palette: palette)
            }
            notebookTab(.history, title: l10n.tabHistory, symbol: "list.bullet.rectangle.portrait") {
                HistoryView(store: store, palette: palette, onOpenCareManagement: { openUtility(.careManagement) })
            }
        }
        .haptic(.tabChange, trigger: store.selectedTab)
        .overlay(alignment: .bottom) {
            UndoToastHost(store: store, palette: palette)
                .zIndex(999)
        }
    }
}

extension RootView {
    @ViewBuilder
    private func notebookTab<Content: View>(
        _ tab: MainTab,
        nav: String? = nil,
        title: String,
        symbol: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        NavigationStack { notebookNavigationChrome(title: nav ?? title, content: content) }
            .tag(tab)
            .tabItem {
                Label {
                    Text(title)
                } icon: {
                    Image(systemName: store.selectedTab == tab ? "\(symbol).fill" : symbol)
                        .symbolEffect(.bounce, value: tabBounceCounts[tab, default: 0])
                        .accessibilityHidden(true)
                }
            }
    }

    private func styledSheet<Content: View>(_ content: Content) -> some View {
        content
            .presentationBackground(palette.background)
            .tint(palette.accent)
            .hapticsEnabled(store.preferences.hapticsEnabled)
            .motionClock(store.clock)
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
                store: store,
                palette: palette,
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
    private func notebookNavigationChrome<Content: View>(
        title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        let base = VStack(spacing: 0) {
            statusBanners
            content()
        }
        .navigationTitle(title)
        .toolbar { ToolbarItemGroup(placement: trailingToolbarPlacement) { trailingToolbarItems } }
        #if os(iOS)
        base.navigationBarTitleDisplayMode(.large).toolbarBackground(palette.background, for: .navigationBar)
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
                Text(l10n.screenHandoffTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .frame(minWidth: 44, minHeight: 44)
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
                Task { await store.cycleQuickTheme(systemIsDark: systemColorScheme == .dark) }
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

    private func toolbarIcon(_ systemName: String) -> some View {
        Image(systemName: systemName)
            .font(.body.weight(.regular))
            .foregroundStyle(palette.primaryText)
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)
    }

    private func openCapture(_ kind: CaptureSheetKind) {
        store.dismissError()
        captureSheetDetent = .large
        activeCaptureSheet = kind
    }

    private func openUtility(_ utility: UtilitySheetKind) {
        store.dismissError()
        resetPostcardDefaultsIfNeeded(for: utility)
        activeUtilitySheet = utility
    }

    private func handleUtilitySheetDismiss() {
        guard let next = pendingUtilitySheet else { return }
        pendingUtilitySheet = nil
        activeUtilitySheet = next
    }

    private func switchUtilitySheet(to next: UtilitySheetKind) {
        store.dismissError()
        resetPostcardDefaultsIfNeeded(for: next)
        if activeUtilitySheet == nil {
            activeUtilitySheet = next
        } else {
            pendingUtilitySheet = next
            activeUtilitySheet = nil
        }
    }

    private func resetPostcardDefaultsIfNeeded(for utility: UtilitySheetKind) {
        guard utility == .postcard else { return }
        store.pendingPostcardDay = nil
        store.pendingPostcardFormat = .text
    }

    private var statusBanners: some View {
        VStack(spacing: 0) {
            if let errorMessage = store.lastErrorMessage {
                InlineErrorBanner(message: errorMessage, closeTitle: l10n.closeAction, palette: palette) {
                    store.dismissError()
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.top, NotebookSpacing.xs)
                .padding(.bottom, NotebookSpacing.xxs)
                .background(palette.background)
            }
        }
    }

    private var privacyShieldOverlay: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "moon.stars")
                    .font(.title2.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .imageScale(.large)
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                Text(l10n.appName).titleRounded(.title2).foregroundStyle(palette.primaryText)
                Text(l10n.privacyShieldSubtitle).font(.subheadline).foregroundStyle(palette.secondaryText)
            }
            .padding(NotebookSpacing.lg)
        }
        .accessibilityElement(children: .combine)
    }
}
