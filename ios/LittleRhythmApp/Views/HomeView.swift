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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var hasAppeared = HomeLaunchAppearanceState.hasAnimatedFirstAppear
    @State private var insightIndex = 0
    @State private var isBrainInsightExpanded = true
    @State private var duplicateConfirmItem: CareItem?
    @State private var customCareLogItem: CareItem?
    @State private var showCustomTummySheet = false
    @State private var isPlayingFirstLogSettle = false

    public init(
        store: AppStore, palette: NurseryPalette, isCaptureSheetOpen: Bool = false,
        onOpenCapture: @escaping (CaptureSheetKind) -> Void,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in },
        onToggleTheme: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.isCaptureSheetOpen = isCaptureSheetOpen
        self.onOpenCapture = onOpenCapture
        self.onOpenUtility = onOpenUtility
        self.onToggleTheme = onToggleTheme
    }

    private var l10n: L10n { store.l10n }
    private var hasActiveTimer: Bool { store.home.activeSleep != nil || store.home.activeFeed != nil }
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
        content
            .presentationDetents([.medium, .large])
            .presentationDragIndicator(.visible)
            .ritamSheetPresentation(palette: palette)
            .tint(palette.accent)
            .hapticsEnabled(store.preferences.hapticsEnabled)
            .motionClock(store.clock)
    }

    private func scrollContent(now: Date) -> some View {
        let timeZone = store.currentTimeZone
        let locale = store.preferences.preferredLocale
        let summary = store.homeDanasSummary
        let morningSummary = store.morningSummary(resolvedTheme: palette.resolvedTheme)
        return ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                HomeHeaderBar(
                    title: headerTitle, ageChip: ageChipLabel(now: now, timeZone: timeZone, locale: locale),
                    l10n: l10n, palette: palette, onToggleTheme: onToggleTheme
                )
                heroSection(
                    summary: summary, morningSummary: morningSummary, now: now, timeZone: timeZone, locale: locale
                )
                .homeAppearStagger(index: 0, isVisible: hasAppeared)
                if dynamicTypeSize >= .accessibility3, store.shouldShowFeedPadHint {
                    HomeFeedPadHintStrip(l10n: l10n, palette: palette) {
                        Task { await store.markFeedPadHintSeen() }
                    }
                }
                HomeDanasBlock(summary: summary, l10n: l10n, palette: palette)
                    .homeAppearStagger(index: 1, isVisible: hasAppeared)
                HomeRecentEntriesSection(store: store, palette: palette, now: now, timeZone: timeZone, locale: locale)
                    .homeAppearStagger(index: 2, isVisible: hasAppeared)
                NotebookHairlineDivider(palette: palette)
                    .padding(.vertical, NotebookSpacing.xs)
                    .homeAppearStagger(index: 3, isVisible: hasAppeared)
                companionSections(now: now, timeZone: timeZone, locale: locale)
                    .homeAppearStagger(index: 4, isVisible: hasAppeared)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs)
            .padding(.bottom, NotebookSpacing.lg)
        }
        .ritamCanvasBackground(palette: palette)
        .safeAreaInset(edge: .bottom, spacing: 0) { pinnedLogPads }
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
            showFeedPadHint: dynamicTypeSize < .accessibility3 && store.shouldShowFeedPadHint,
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
        HomeOptionalCareSection(
            store: store, palette: palette, now: now, timeZone: timeZone, locale: locale,
            onOpenCareManagement: { onOpenUtility(.careManagement) },
            onDuplicateCareItem: { duplicateConfirmItem = $0 },
            onCustomCareLog: { customCareLogItem = $0 },
            onCustomTummyTime: { showCustomTummySheet = true }
        )
        if store.preferences.brainInsightsEnabled, !store.contextualInsights.isEmpty {
            HomeBrainInsightCard(
                store: store, palette: palette, locale: locale,
                insightIndex: $insightIndex, isExpanded: $isBrainInsightExpanded
            )
        }
        if store.preferences.momNotesEnabled, let note = store.currentMomNote {
            HomeMomSupportStrip(note: note, locale: locale, l10n: l10n, palette: palette) { store.dismissMomNote() }
        }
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

private struct HomeHeaderBar: View {
    let title: String
    let ageChip: String?
    let l10n: L10n
    let palette: NurseryPalette
    let onToggleTheme: () -> Void
    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let isNight = palette.resolvedTheme == .night
        let toggleLabel = isNight ? l10n.homeThemeSwitchToDayAction : l10n.homeThemeSwitchToNightAction
        let toggleBorderColor =
            contrast == .increased
            ? palette.primaryText.opacity(
                isNight
                    ? RitamSurfaceStyleResolver.nightIncreasedContrastEdgeOpacity
                    : RitamSurfaceStyleResolver.dayIncreasedContrastEdgeOpacity
            )
            : palette.hairline
        HStack(alignment: .center, spacing: NotebookSpacing.sm) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(title).titleRounded(.title2, weight: .bold).foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader)
                if let ageChip {
                    Text(ageChip).font(.footnote.weight(.semibold)).foregroundStyle(palette.tintDelightInk)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.horizontal, NotebookSpacing.sm).padding(.vertical, NotebookSpacing.xxs)
                        .background(Capsule().fill(palette.tintDelight))
                        .overlay(
                            Capsule().strokeBorder(
                                palette.tintDelightInk.opacity(contrast == .increased ? 0.70 : 0.18),
                                lineWidth: contrast == .increased ? 1.0 : 0.5
                            )
                        )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onToggleTheme) {
                Image(systemName: isNight ? "sun.max.fill" : "moon.fill")
                    .font(.body.weight(.semibold)).symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isNight ? palette.tintDelightInk : palette.accent)
                    .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                    .background(Circle().fill(palette.surface))
                    .overlay(
                        Circle().strokeBorder(toggleBorderColor, lineWidth: contrast == .increased ? 1.0 : 0.5)
                    )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel(toggleLabel)
            .accessibilityValue(isNight ? l10n.themeNightName : l10n.themeDayName)
            .accessibilityIdentifier("home.theme.toggle")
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
