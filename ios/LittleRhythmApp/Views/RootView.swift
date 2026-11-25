import LittleRhythmCore
import SwiftUI

public enum CaptureSheetKind: String, Identifiable {
    case feed
    case diaper
    case sleep
    case editActiveSleep

    public var id: String { rawValue }
}

public enum UtilitySheetKind: String, Identifiable {
    case handoff
    case checkup
    case postcard
    case settings
    case careManagement
    case backupImport
    case feedback

    public var id: String { rawValue }
}

/// Top-level app container resolving theme, onboarding gate, 4 native navigation tabs,
/// Undo banner, and the App Switcher privacy shield.
public struct RootView: View {
    @Bindable var store: AppStore
    @Environment(\.colorScheme) private var systemColorScheme
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var activeCaptureSheet: CaptureSheetKind? = nil
    @State private var captureSheetDetent: PresentationDetent = .large
    @State private var activeUtilitySheet: UtilitySheetKind? = nil
    @State private var pendingUtilitySheet: UtilitySheetKind? = nil

    public init(store: AppStore) {
        self.store = store
    }

    private var resolvedTheme: ResolvedTheme {
        store.resolvedTheme(systemIsDark: systemColorScheme == .dark)
    }

    private var palette: NurseryPalette {
        NurseryPalette.palette(for: resolvedTheme)
    }

    private var l10n: L10n {
        store.l10n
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
            palette.background
                .ignoresSafeArea()

            if !store.isBootstrapped {
                ProgressView()
                    .tint(palette.primaryText)
            } else if !store.preferences.hasCompletedOnboarding {
                OnboardingView(store: store, palette: palette)
            } else {
                mainShell
            }

            if store.isPrivacyShieldActive {
                privacyShieldOverlay
            }
        }
        .preferredColorScheme(palette.colorScheme)
        .tint(palette.accent)
        .task {
            await store.bootstrap()
        }
        .onChange(of: scenePhase) { _, newPhase in
            store.isPrivacyShieldActive = (newPhase != .active)
            if newPhase == .active {
                Task { await store.reloadAll() }
            } else if newPhase == .background {
                DatabaseLocator.purgeTemporaryExportFiles()
            }
        }
        .onChange(of: store.selectedTab) { _, nextTab in
            switch nextTab {
            case .rhythm:
                Task { await store.recordFeedbackFeatureUsed(.ritam) }
            case .science:
                Task { await store.recordFeedbackFeatureUsed(.nauka) }
            case .home, .history:
                break
            }
        }
        .onChange(of: activeUtilitySheet) { _, nextSheet in
            switch nextSheet {
            case .handoff:
                Task { await store.recordFeedbackFeatureUsed(.handoff) }
            case .checkup:
                Task { await store.recordFeedbackFeatureUsed(.checkup) }
            case .postcard, .settings, .careManagement, .backupImport, .feedback, nil:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .littleRhythmStoreDidMutate)) { _ in
            Task { await store.reloadAll() }
        }
        .sheet(item: $activeCaptureSheet) { sheet in
            Group {
                switch sheet {
                case .feed:
                    FeedCaptureSheet(store: store, palette: palette)
                case .diaper:
                    DiaperCaptureSheet(store: store, palette: palette)
                case .sleep:
                    SleepCaptureSheet(store: store, palette: palette, editingActiveSleep: false)
                case .editActiveSleep:
                    EditActiveSleepSheet(store: store, palette: palette)
                }
            }
            .presentationDetents([.medium, .large], selection: $captureSheetDetent)
            .presentationDragIndicator(.visible)
            .presentationBackground(palette.background)
            .tint(palette.accent)
        }
        .sheet(item: $activeUtilitySheet, onDismiss: {
            if let next = pendingUtilitySheet {
                pendingUtilitySheet = nil
                activeUtilitySheet = next
            }
        }) { sheet in
            Group {
                switch sheet {
                case .handoff:
                    ShiftHandoffSheet(store: store, palette: palette)
                case .checkup:
                    CheckupSheet(store: store, palette: palette)
                case .postcard:
                    FamilyPostcardSheet(store: store, palette: palette)
                case .settings:
                    SettingsSheet(
                        store: store,
                        palette: palette,
                        onOpenBackupImport: {
                            switchUtilitySheet(to: .backupImport)
                        },
                        onOpenPostcard: {
                            switchUtilitySheet(to: .postcard)
                        },
                        onOpenFeedback: {
                            switchUtilitySheet(to: .feedback)
                        }
                    )
                case .careManagement:
                    CareItemsManagementSheet(store: store, palette: palette)
                case .backupImport:
                    BackupImportSheet(store: store, palette: palette)
                case .feedback:
                    FeedbackSheet(store: store, palette: palette)
                }
            }
            .presentationBackground(palette.background)
            .tint(palette.accent)
        }
    }

    private var mainShell: some View {
        TabView(selection: $store.selectedTab) {
            NavigationStack {
                notebookNavigationChrome(title: l10n.appName) {
                    HomeView(
                        store: store,
                        palette: palette,
                        onOpenCapture: { kind in
                            store.dismissError()
                            captureSheetDetent = .large
                            activeCaptureSheet = kind
                        },
                        onOpenUtility: { utility in
                            store.dismissError()
                            activeUtilitySheet = utility
                        }
                    )
                }
            }
            .tag(MainTab.home)
            .tabItem {
                Label(l10n.tabHome, systemImage: "house")
            }

            NavigationStack {
                notebookNavigationChrome(title: l10n.tabRhythm) {
                    RitamView(store: store, palette: palette)
                }
            }
            .tag(MainTab.rhythm)
            .tabItem {
                Label(l10n.tabRhythm, systemImage: "clock")
            }

            NavigationStack {
                notebookNavigationChrome(title: l10n.tabScience) {
                    NaukaView(store: store, palette: palette)
                }
            }
            .tag(MainTab.science)
            .tabItem {
                Label(l10n.tabScience, systemImage: "book")
            }

            NavigationStack {
                notebookNavigationChrome(title: l10n.tabHistory) {
                    HistoryView(
                        store: store,
                        palette: palette,
                        onOpenCareManagement: {
                            store.dismissError()
                            activeUtilitySheet = .careManagement
                        }
                    )
                }
            }
            .tag(MainTab.history)
            .tabItem {
                Label(l10n.tabHistory, systemImage: "list.bullet.rectangle.portrait")
            }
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
            .toolbar {
                ToolbarItemGroup(placement: trailingToolbarPlacement) {
                    if !dynamicTypeSize.isAccessibilitySize {
                        Button {
                            store.dismissError()
                            activeUtilitySheet = .handoff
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
                            Button {
                                store.dismissError()
                                activeUtilitySheet = .handoff
                            } label: {
                                Label(l10n.screenHandoffTitle, systemImage: "arrow.left.arrow.right")
                            }
                        }

                        Button {
                            store.dismissError()
                            activeUtilitySheet = .checkup
                        } label: {
                            Label(l10n.screenCheckupTitle, systemImage: "doc.text")
                        }

                        Button {
                            store.dismissError()
                            activeUtilitySheet = .postcard
                        } label: {
                            Label(l10n.screenPostcardTitle, systemImage: "envelope.open")
                        }

                        Divider()

                        Button {
                            Task { await store.cycleQuickTheme(systemIsDark: systemColorScheme == .dark) }
                        } label: {
                            Label(
                                resolvedTheme == .night ? l10n.themeDayName : l10n.themeNightName,
                                systemImage: resolvedTheme == .night ? "sun.max" : "moon"
                            )
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.body.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(l10n.moreMenuTitle)

                    Button {
                        store.dismissError()
                        activeUtilitySheet = .settings
                    } label: {
                        Image(systemName: "gearshape")
                            .font(.body.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                            .frame(width: 44, height: 44)
                    }
                    .accessibilityLabel(l10n.screenSettingsTitle)
                }
            }

        #if os(iOS)
        base
            .navigationBarTitleDisplayMode(.large)
            .toolbarBackground(palette.background, for: .navigationBar)
        #else
        base
        #endif
    }

    private func switchUtilitySheet(to next: UtilitySheetKind) {
        store.dismissError()
        if activeUtilitySheet == nil {
            activeUtilitySheet = next
        } else {
            pendingUtilitySheet = next
            activeUtilitySheet = nil
        }
    }

    @ViewBuilder
    private var statusBanners: some View {
        if store.lastErrorMessage != nil || store.undoBanner != nil {
            VStack(spacing: NotebookSpacing.xs) {
                if let errorMessage = store.lastErrorMessage {
                    InlineErrorBanner(
                        message: errorMessage,
                        closeTitle: l10n.closeAction,
                        palette: palette
                    ) {
                        store.dismissError()
                    }
                    .padding(.horizontal, NotebookSpacing.screenInset)
                }

                if let undoBanner = store.undoBanner {
                    HStack(spacing: NotebookSpacing.sm) {
                        Text(l10n.undoBannerTitle(for: undoBanner))
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.primaryText)
                        Spacer()
                        Button {
                            Task { await store.performUndo() }
                        } label: {
                            Text(l10n.undoBannerActionTitle(for: undoBanner))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(palette.accent)
                                .frame(minWidth: 48, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, NotebookSpacing.md)
                    .padding(.vertical, NotebookSpacing.xxs)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                            .stroke(palette.border, lineWidth: 1)
                    )
                    .padding(.horizontal, NotebookSpacing.screenInset)
                }
            }
            .padding(.top, NotebookSpacing.xs)
            .padding(.bottom, NotebookSpacing.xxs)
            .background(palette.background)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: store.undoBanner?.id)
        }
    }

    private var privacyShieldOverlay: some View {
        ZStack {
            palette.background.ignoresSafeArea()
            VStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "moon.stars")
                    .font(.title2)
                    .imageScale(.large)
                    .foregroundStyle(palette.accent)
                Text(l10n.appName)
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                Text(l10n.privacyShieldSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
            .padding(NotebookSpacing.lg)
        }
        .accessibilityElement(children: .combine)
    }
}
