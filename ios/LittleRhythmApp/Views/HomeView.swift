import LittleRhythmCore
import SwiftUI

@MainActor
private enum HomeLaunchAppearanceState {
    static var hasAnimatedFirstAppear = false
}

/// Build #1 Home screen (`ADR-034`, Spec §6.1): header with moon/sun override, unified Hero card + Morning Bubble,
/// Danas 3 soft tiles, Last entries + `"Svi zapisi"`, companions, and pinned 64 pt thumb-zone pads.
public struct HomeView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let isCaptureSheetOpen: Bool
    let onOpenCapture: (CaptureSheetKind) -> Void
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onToggleTheme: () -> Void
    let mascotNamespace: Namespace.ID?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var hasAppeared = HomeLaunchAppearanceState.hasAnimatedFirstAppear
    @State private var isOptionalCareExpanded = false
    @State private var duplicateConfirmItem: CareItem?
    @State private var customCareLogItem: CareItem?
    @State private var showCustomTummySheet = false
    @State private var isPlayingFirstLogSettle = false

    public init(
        store: AppStore, palette: NurseryPalette, isCaptureSheetOpen: Bool = false,
        mascotNamespace: Namespace.ID? = nil,
        onOpenCapture: @escaping (CaptureSheetKind) -> Void,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in },
        onToggleTheme: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.isCaptureSheetOpen = isCaptureSheetOpen
        self.mascotNamespace = mascotNamespace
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
            .onAppear {
                guard !hasAppeared else { return }
                HomeLaunchAppearanceState.hasAnimatedFirstAppear = true
                hasAppeared = true
            }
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
        return ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                RitamTabHeader(
                    title: headerTitle, subtitleChip: ageChipLabel(now: now, timeZone: timeZone, locale: locale),
                    l10n: l10n, palette: palette, onToggleTheme: onToggleTheme, onOpenUtility: onOpenUtility
                )
                if isFirstRunEmptyHome {
                    if store.hasZajednoHomeBanner {
                        ZajednoHomeBanner(store: store, palette: palette, timeZone: timeZone)
                            .transition(.opacity)
                    }
                    HomeEmptyStateCard(
                        l10n: l10n, palette: palette, showFeedPadHint: store.shouldShowFeedPadHint,
                        mascotNamespace: mascotNamespace
                    )
                    .homeAppearStagger(index: 0, isVisible: hasAppeared)
                } else {
                    populatedHomeContent(
                        summary: summary,
                        morningSummary: morningSummary,
                        now: now,
                        timeZone: timeZone,
                        locale: locale
                    )
                }
            }
            .motion(.select, value: store.hasZajednoHomeBanner)
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs).padding(.bottom, NotebookSpacing.lg)
        }
        .ritamCanvasBackground(palette: palette)
        .safeAreaInset(edge: .bottom, spacing: 0) { pinnedLogPads }
    }

    @ViewBuilder
    private func populatedHomeContent(
        summary: HomeDanasSummary,
        morningSummary: MorningSummary?,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale
    ) -> some View {
        heroSection(
            summary: summary, morningSummary: morningSummary, now: now, timeZone: timeZone, locale: locale
        )
        .homeAppearStagger(index: 0, isVisible: hasAppeared)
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
        HomeDanasBlock(summary: summary, l10n: l10n, palette: palette)
            .homeAppearStagger(index: 1, isVisible: hasAppeared)
        HomeRecentEntriesSection(
            store: store, palette: palette, now: now, timeZone: timeZone, locale: locale
        )
        .homeAppearStagger(index: 2, isVisible: hasAppeared)
        WeeklyChangeHomeSlot(store: store, palette: palette, now: now, timeZone: timeZone)
        NotebookHairlineDivider(palette: palette).padding(.vertical, NotebookSpacing.xs)
            .homeAppearStagger(index: 3, isVisible: hasAppeared)
        companionSections(now: now, timeZone: timeZone, locale: locale)
            .homeAppearStagger(index: 4, isVisible: hasAppeared)
    }

    @ViewBuilder
    private func heroSection(
        summary: HomeDanasSummary, morningSummary: MorningSummary?,
        now: Date, timeZone: TimeZone, locale: AppLocale
    ) -> some View {
        if hasActiveTimer {
            HomeLiveTimerSurface(store: store, palette: palette, now: now, timeZone: timeZone, locale: locale) {
                onOpenCapture(.editActiveSleep)
            }
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HomeHeroCard(
                    summary: summary, volumeUnit: store.babyProfile.volumeUnit, timeZone: timeZone,
                    l10n: l10n, palette: palette, isSettlingFirstLog: isPlayingFirstLogSettle,
                    recentCommit: recentlyCreatedEvent
                )
                if let morningSummary {
                    HomeMorningBubble(summary: morningSummary, locale: locale, palette: palette)
                }
            }
        }
    }

    private var recentlyCreatedEvent: BabyEvent? {
        if case .created(let event) = store.undoBanner { return event }
        return nil
    }

    private var pinnedLogPads: some View {
        HomeQuickCaptureActions(
            hasActiveSleep: store.home.activeSleep != nil, hasActiveFeed: store.home.activeFeed != nil,
            suggestedNextBreastSide: store.suggestedNextBreastSide,
            showFeedPadHint: !isFirstRunEmptyHome && dynamicTypeSize < .accessibility3 && store.shouldShowFeedPadHint,
            isSubmitting: store.isSubmitting, l10n: l10n, palette: palette,
            onOpenCapture: { kind in
                if kind == .feed { Task { await store.markFeedPadHintSeen() } }
                onOpenCapture(kind)
            },
            onStopSleepTimer: { Task { _ = await store.stopSleep() } },
            onStartFeedTimer: {
                let side = store.suggestedNextBreastSide ?? .left
                Task {
                    await store.markFeedPadHintSeen()
                    _ = await store.startFeedTimer(side: side)
                }
            },
            onStartSleepTimer: { Task { _ = await store.startSleep() } },
            onDismissFeedPadHint: { Task { await store.markFeedPadHintSeen() } }
        )
    }

    @ViewBuilder
    private func companionSections(now: Date, timeZone: TimeZone, locale: AppLocale) -> some View {
        if store.isZajednoSharingWithPartner {
            ZajednoSendHugRow(store: store, palette: palette)
        }
        DisclosureGroup(isExpanded: $isOptionalCareExpanded) {
            HomeOptionalCareSection(
                store: store, palette: palette, now: now, timeZone: timeZone, locale: locale,
                onOpenCareManagement: { onOpenUtility(.careManagement) },
                onDuplicateCareItem: { duplicateConfirmItem = $0 },
                onCustomCareLog: { customCareLogItem = $0 },
                onCustomTummyTime: { showCustomTummySheet = true }
            )
            .padding(.top, NotebookSpacing.xs)
        } label: {
            Text(l10n.homeOptionalCareToggleTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(.horizontal, NotebookSpacing.sm)
        .padding(.vertical, NotebookSpacing.xs)
        .notebookLedgerSurface(palette: palette)
        .motion(.select, value: isOptionalCareExpanded)
        .accessibilityIdentifier("home.optionalCare.toggle")

        if store.shouldShowHomeFeedbackCard(at: now) {
            HomeFeedbackPromptCard(
                l10n: l10n, palette: palette,
                onShareThought: {
                    Task { await store.dismissHomeFeedbackPrompt() }
                    onOpenUtility(.feedback)
                },
                onDismiss: { Task { await store.dismissHomeFeedbackPrompt() } }
            )
        } else if store.shouldShowHomeBackupReminderCard(at: now) {
            HomeBackupReminderCard(
                l10n: l10n, palette: palette,
                lastBackupExportedAtUtc: store.preferences.lastBackupExportedAtUtc,
                timeZone: timeZone,
                onPrepareBackup: { onOpenUtility(.backupImport) },
                onDismiss: { Task { await store.dismissHomeBackupReminder() } }
            )
        }
    }

    private var headerTitle: String {
        let nick = (store.babyProfile.nickname ?? store.preferences.optionalBabyNickname)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        return (nick?.isEmpty == false ? nick : nil) ?? l10n.appName
    }

    private func ageChipLabel(now: Date, timeZone: TimeZone, locale: AppLocale) -> String? {
        store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatWorldDayLabel(birthDateIso: $0, now: now, timeZone: timeZone, locale: locale)
        }
    }
}

private struct HomeAppearStaggerModifier: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    let index: Int
    let isVisible: Bool

    func body(content: Content) -> some View {
        let resolved = MotionResolver.resolve(.appear, reduceMotion: reduceMotion, clock: clock)
        let delay = resolved.staggerDelay(forIndex: index)
        let animation = resolved.animation.map { delay > 0 ? $0.delay(delay) : $0 }
        content.opacity(isVisible ? 1 : 0).offset(y: isVisible || reduceMotion ? 0 : 10)
            .animation(animation, value: isVisible)
    }
}

extension View {
    fileprivate func homeAppearStagger(index: Int, isVisible: Bool) -> some View {
        modifier(HomeAppearStaggerModifier(index: index, isVisible: isVisible))
    }
}
