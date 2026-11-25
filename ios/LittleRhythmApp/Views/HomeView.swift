import LittleRhythmCore
import SwiftUI

/// Quiet Bedside Notebook home screen with active sleep/feed strips,
/// the shared `Poslednji zapisi` ledger, 52pt capture actions, and optional
/// below-the-fold companions (`Dnevna nega`, `Vreme na stomaku`, Brain micro-insight).
public struct HomeView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenCapture: (CaptureSheetKind) -> Void
    let onOpenUtility: (UtilitySheetKind) -> Void

    @State private var insightIndex = 0
    @State private var isBrainInsightExpanded = true
    @State private var duplicateConfirmItem: CareItem?
    @State private var customCareLogItem: CareItem?
    @State private var showCustomTummySheet = false

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onOpenCapture: @escaping (CaptureSheetKind) -> Void,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in }
    ) {
        self.store = store
        self.palette = palette
        self.onOpenCapture = onOpenCapture
        self.onOpenUtility = onOpenUtility
    }

    private var l10n: L10n { store.l10n }

    public var body: some View {
        let needsOneSecondTick =
            store.home.activeSleep != nil
            || (store.home.activeFeed != nil && !(store.home.activeFeed?.isPaused ?? true))

        TimelineView(.periodic(from: .now, by: needsOneSecondTick ? 1.0 : 20.0)) { context in
            scrollContent(now: context.date)
        }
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
        }
        .sheet(isPresented: $showCustomTummySheet) {
            TummyTimeCustomLogSheet(store: store, palette: palette)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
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

        return ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.screenInset) {
                topSections(now: now, timeZone: timeZone, locale: locale)

                NotebookHairlineDivider(palette: palette)

                companionSections(now: now, timeZone: timeZone, locale: locale)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .background(palette.background)
    }

    @ViewBuilder
    private func topSections(now: Date, timeZone: TimeZone, locale: AppLocale) -> some View {
        if let headerMeta = optionalHeaderSubtitle(now: now, timeZone: timeZone, locale: locale) {
            Text(headerMeta)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
        }

        if let sleepDraft = store.home.activeSleep {
            HomeActiveSleepStrip(
                draft: sleepDraft,
                store: store,
                palette: palette,
                now: now,
                timeZone: timeZone,
                locale: locale
            ) {
                onOpenCapture(.editActiveSleep)
            }
        }

        if let feedDraft = store.home.activeFeed {
            HomeActiveFeedStrip(
                draft: feedDraft,
                store: store,
                palette: palette,
                now: now,
                timeZone: timeZone,
                locale: locale
            )
        }

        HomeRecentEntriesSection(store: store, palette: palette, now: now, timeZone: timeZone, locale: locale)

        HomeQuickCaptureActions(
            hasActiveSleep: store.home.activeSleep != nil,
            l10n: l10n,
            palette: palette,
            onOpenCapture: onOpenCapture
        )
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

    // MARK: - Optional Baby Subheadline

    private func optionalHeaderSubtitle(
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale
    ) -> String? {
        let nick = (store.babyProfile.nickname ?? store.preferences.optionalBabyNickname)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let age = store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatBabyAge(birthDateIso: $0, now: now, timeZone: timeZone, locale: locale)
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
