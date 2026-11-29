import LittleRhythmCore
import SwiftUI

/// Tracks first-appear-per-launch state so Home `appear` stagger runs once per launch
/// and never replays on tab switches (`ADR-024`).
@MainActor
private enum HomeLaunchAppearanceState {
    static var hasAnimatedFirstAppear = false
}

/// Tactile & Canvas Craft v4 (ADR-025) home screen with unboxed `"Danas"` hero telemetry,
/// the 3-pad bedside instrument deck, unboxed `"Poslednji zapisi"` ledger, prominent active
/// timer strips, and below-the-fold companions (`Dnevna nega`, `Vreme na stomaku`, micro-insight).
public struct HomeView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let isCaptureSheetOpen: Bool
    let onOpenCapture: (CaptureSheetKind) -> Void
    let onOpenUtility: (UtilitySheetKind) -> Void

    @State private var hasAppeared = HomeLaunchAppearanceState.hasAnimatedFirstAppear
    @State private var insightIndex = 0
    @State private var isBrainInsightExpanded = true
    @State private var duplicateConfirmItem: CareItem?
    @State private var customCareLogItem: CareItem?
    @State private var showCustomTummySheet = false
    @State private var isPlayingFirstLogSettle = false

    public init(
        store: AppStore,
        palette: NurseryPalette,
        isCaptureSheetOpen: Bool = false,
        onOpenCapture: @escaping (CaptureSheetKind) -> Void,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in }
    ) {
        self.store = store
        self.palette = palette
        self.isCaptureSheetOpen = isCaptureSheetOpen
        self.onOpenCapture = onOpenCapture
        self.onOpenUtility = onOpenUtility
    }

    private var l10n: L10n { store.l10n }
    private var undoRotorActionTitle: String {
        guard let banner = store.undoBanner else { return l10n.undoCreatedAction }
        return l10n.undoBannerActionTitle(for: banner)
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 60.0)) { _ in
            scrollContent(now: store.currentNow)
        }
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
                store: store,
                isCaptureSheetOpen: isCaptureSheetOpen,
                isPlaying: $isPlayingFirstLogSettle
            )
        )
        .confirmationDialog(
            l10n.careDuplicateConfirmTitle,
            isPresented: Binding(
                get: { duplicateConfirmItem != nil },
                set: { if !$0 { duplicateConfirmItem = nil } }
            ),
            titleVisibility: .visible
        ) {
            duplicateConfirmActions
        } message: {
            Text(l10n.careDuplicateConfirmBody)
        }
        .sheet(item: $customCareLogItem) { item in
            CareQuickCustomLogSheet(item: item, store: store, palette: palette)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
        }
        .sheet(isPresented: $showCustomTummySheet) {
            TummyTimeCustomLogSheet(store: store, palette: palette)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
        }
    }

    @ViewBuilder
    private var duplicateConfirmActions: some View {
        if let item = duplicateConfirmItem {
            Button(l10n.careDuplicateConfirmAction) {
                Task {
                    _ = await store.logCareEntry(
                        itemId: item.id,
                        offset: .now,
                        bypassDuplicateGuard: true
                    )
                    duplicateConfirmItem = nil
                }
            }
        }
        Button(l10n.cancelAction, role: .cancel) {
            duplicateConfirmItem = nil
        }
    }

    private func scrollContent(now: Date) -> some View {
        let timeZone = store.currentTimeZone
        let locale = store.preferences.preferredLocale
        let summary = store.homeDanasSummary
        let hasActiveTimer = store.home.activeSleep != nil || store.home.activeFeed != nil

        return ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                topSections(
                    summary: summary,
                    hasActiveTimer: hasActiveTimer,
                    now: now,
                    timeZone: timeZone,
                    locale: locale
                )

                NotebookHairlineDivider(palette: palette)
                    .padding(.vertical, NotebookSpacing.xs)
                    .homeAppearStagger(index: 3, isVisible: hasAppeared)

                companionSections(now: now, timeZone: timeZone, locale: locale)
                    .homeAppearStagger(index: 4, isVisible: hasAppeared)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.md)
            .padding(.bottom, NotebookSpacing.xl)
        }
        .background(palette.background)
    }

    @ViewBuilder
    private func topSections(
        summary: HomeDanasSummary,
        hasActiveTimer: Bool,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale
    ) -> some View {
        if let headerMeta = optionalHeaderSubtitle(now: now, timeZone: timeZone, locale: locale) {
            Text(headerMeta).font(.subheadline).foregroundStyle(palette.secondaryText)
        }
        activeTimerStrips(now: now, timeZone: timeZone, locale: locale)
        HomeDanasBlock(
            summary: summary,
            volumeUnit: store.babyProfile.volumeUnit,
            l10n: l10n,
            palette: palette,
            hasActiveTimer: hasActiveTimer,
            isSettlingFirstLog: isPlayingFirstLogSettle
        )
        .homeAppearStagger(index: 0, isVisible: hasAppeared)
        HomeQuickCaptureActions(
            hasActiveSleep: store.home.activeSleep != nil,
            hasActiveFeed: store.home.activeFeed != nil,
            suggestedNextBreastSide: store.suggestedNextBreastSide,
            showFeedPadHint: store.shouldShowFeedPadHint,
            l10n: l10n,
            palette: palette,
            onOpenCapture: { kind in
                if kind == .feed {
                    Task { await store.markFeedPadHintSeen() }
                }
                onOpenCapture(kind)
            },
            onStartFeedTimer: {
                let side = store.suggestedNextBreastSide ?? .left
                Task {
                    await store.markFeedPadHintSeen()
                    _ = await store.startFeedTimer(side: side)
                }
            },
            onStartSleepTimer: {
                Task { _ = await store.startSleep() }
            },
            onDismissFeedPadHint: {
                Task { await store.markFeedPadHintSeen() }
            }
        )
        .homeAppearStagger(index: 1, isVisible: hasAppeared)
        HomeRecentEntriesSection(store: store, palette: palette, now: now, timeZone: timeZone, locale: locale)
            .homeAppearStagger(index: 2, isVisible: hasAppeared)
    }

    @ViewBuilder
    private func activeTimerStrips(now: Date, timeZone: TimeZone, locale: AppLocale) -> some View {
        if let sleepDraft = store.home.activeSleep {
            HomeActiveSleepStrip(
                draft: sleepDraft, store: store, palette: palette, now: now,
                timeZone: timeZone, locale: locale, allowPulse: true
            ) { onOpenCapture(.editActiveSleep) }
            .homeAppearStagger(index: 0, isVisible: hasAppeared)
        }
        if let feedDraft = store.home.activeFeed {
            HomeActiveFeedStrip(
                draft: feedDraft, store: store, palette: palette, now: now,
                timeZone: timeZone, locale: locale, allowPulse: store.home.activeSleep == nil
            )
            .homeAppearStagger(index: 0, isVisible: hasAppeared)
        }
    }

    @ViewBuilder
    private func companionSections(now: Date, timeZone: TimeZone, locale: AppLocale) -> some View {
        HomeOptionalCareSection(
            store: store,
            palette: palette,
            now: now,
            timeZone: timeZone,
            locale: locale,
            onOpenCareManagement: { onOpenUtility(.careManagement) },
            onDuplicateCareItem: { duplicateConfirmItem = $0 },
            onCustomCareLog: { customCareLogItem = $0 },
            onCustomTummyTime: { showCustomTummySheet = true }
        )

        if store.preferences.brainInsightsEnabled, !store.contextualInsights.isEmpty {
            HomeBrainInsightCard(
                store: store,
                palette: palette,
                locale: locale,
                insightIndex: $insightIndex,
                isExpanded: $isBrainInsightExpanded
            )
        }

        if store.preferences.momNotesEnabled, let note = store.currentMomNote {
            HomeMomSupportStrip(
                note: note,
                locale: locale,
                l10n: l10n,
                palette: palette
            ) {
                store.dismissMomNote()
            }
        }

        if store.shouldShowHomeFeedbackCard(at: now) {
            HomeFeedbackPromptCard(
                l10n: l10n,
                palette: palette,
                onShareThought: {
                    Task { await store.dismissHomeFeedbackPrompt() }
                    onOpenUtility(.feedback)
                },
                onDismiss: {
                    Task { await store.dismissHomeFeedbackPrompt() }
                }
            )
        }
    }
}

extension HomeView {
    // MARK: - Optional Baby Subheadline

    private func optionalHeaderSubtitle(
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale
    ) -> String? {
        let nick = (store.babyProfile.nickname ?? store.preferences.optionalBabyNickname)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let age = store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatWorldDayLabel(birthDateIso: $0, now: now, timeZone: timeZone, locale: locale)
        }

        switch (nick?.isEmpty == false ? nick : nil, age) {
        case (let nickname?, let ageText?):
            return "\(nickname) · \(ageText)"
        case (let nickname?, nil):
            return nickname
        case (nil, let ageText?):
            return ageText
        case (nil, nil):
            return nil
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

        content
            .opacity(isVisible ? 1 : 0)
            .offset(y: isVisible || reduceMotion ? 0 : 10)
            .animation(animation, value: isVisible)
    }
}

extension View {
    fileprivate func homeAppearStagger(index: Int, isVisible: Bool) -> some View {
        modifier(HomeAppearStaggerModifier(index: index, isVisible: isVisible))
    }
}
