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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var insightIndex: Int = 0
    @State private var isBrainInsightExpanded: Bool = true
    @State private var duplicateConfirmItem: CareItem? = nil
    @State private var customCareLogItem: CareItem? = nil
    @State private var showCustomTummySheet: Bool = false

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
        let needsOneSecondTick = store.home.activeSleep != nil
            || (store.home.activeFeed != nil && !(store.home.activeFeed?.isPaused ?? true))

        TimelineView(.periodic(from: .now, by: needsOneSecondTick ? 1.0 : 20.0)) { context in
            let now = context.date
            let tz = store.currentTimeZone
            let locale = store.preferences.preferredLocale

            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.screenInset) {
                    if let headerMeta = optionalHeaderSubtitle(now: now, tz: tz, locale: locale) {
                        Text(headerMeta)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryText)
                    }

                    if let sleepDraft = store.home.activeSleep {
                        activeSleepStrip(draft: sleepDraft, now: now, tz: tz, locale: locale)
                    }

                    if let feedDraft = store.home.activeFeed {
                        activeFeedStrip(draft: feedDraft, now: now, tz: tz, locale: locale)
                    }

                    ledgerSection(now: now, tz: tz, locale: locale)

                    actionStack

                    NotebookHairlineDivider(palette: palette)

                    careAndMovementSection(now: now, tz: tz, locale: locale)

                    if store.preferences.brainInsightsEnabled, !store.contextualInsights.isEmpty {
                        brainMicroInsightCard(locale: locale)
                    }

                    if store.preferences.momNotesEnabled, let note = store.currentMomNote {
                        momSupportStrip(note: note, locale: locale)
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
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
        }
        .confirmationDialog(
            l10n.careDuplicateConfirmTitle,
            isPresented: Binding(
                get: { duplicateConfirmItem != nil },
                set: { if !$0 { duplicateConfirmItem = nil } }
            ),
            titleVisibility: .visible
        ) {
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

    // MARK: - Optional Baby Subheadline

    private func optionalHeaderSubtitle(
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> String? {
        let nick = (store.babyProfile.nickname ?? store.preferences.optionalBabyNickname)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let age = store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatBabyAge(birthDateIso: $0, now: now, timeZone: tz, locale: locale)
        }

        switch (nick?.isEmpty == false ? nick : nil, age) {
        case (let n?, let a?):
            return "\(n) · \(a)"
        case (let n?, nil):
            return n
        case (nil, let a?):
            return a
        case (nil, nil):
            return nil
        }
    }

    // MARK: - Active Sleep Strip

    private func activeSleepStrip(
        draft: ActiveSleepDraft,
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> some View {
        let monotonic = store.currentMonotonicSample()
        let elapsed = draft.elapsedSeconds(at: now, monotonic: monotonic)
        let elapsedText = formatHMS(elapsed)
        let clockText = SerbianFormatter.formatClock24(draft.startedAtUtc, in: tz)
        let spokenDuration = SerbianFormatter.formatDuration(
            seconds: elapsed,
            locale: locale
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    activeSleepHeaderMeta(clockText: clockText)
                    Text(elapsedText)
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .accessibilityValue(spokenDuration)
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    activeSleepHeaderMeta(clockText: clockText)
                    Spacer(minLength: NotebookSpacing.xs)
                    Text(elapsedText)
                        .font(.title2.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .accessibilityValue(spokenDuration)
                }
            }

            // Live SleepTag chips
            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 108), spacing: NotebookSpacing.xs)],
                alignment: .leading,
                spacing: NotebookSpacing.xs
            ) {
                ForEach(SleepTag.allCases, id: \.self) { tag in
                    let isSelected = draft.tags.contains(tag)
                    Button {
                        var nextTags = draft.tags
                        if isSelected {
                            nextTags.removeAll { $0 == tag }
                        } else {
                            nextTags.append(tag)
                        }
                        Task {
                            _ = await store.updateActiveSleep(startedAtUtc: draft.startedAtUtc, tags: nextTags)
                        }
                    } label: {
                        Text(l10n.sleepTagTitle(tag))
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: isSelected,
                            accent: palette.accent
                        )
                    )
                    .disabled(store.isSubmitting)
                }
            }

            if draft.hasClockRollback(at: now, monotonic: monotonic) {
                noticeStrip(text: l10n.sleepClockRollbackNotice)
            } else if draft.isLongRunning(at: now, monotonic: monotonic) {
                noticeStrip(text: l10n.sleepLongRunningNotice)
            }

            Button {
                Task { _ = await store.stopSleep() }
            } label: {
                Text(l10n.sleepStopAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .disabled(store.isSubmitting)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    adjustTimerButton
                    discardTimerButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    adjustTimerButton
                    discardTimerButton
                }
            }
        }
        .nurseryCard(palette: palette, strokeColor: palette.accent)
    }

    private func activeSleepHeaderMeta(clockText: String) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Label(l10n.sleepInProgressTitle, systemImage: "moon.stars")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)

            Text("\(l10n.sleepStartedAtPrefix) \(clockText)")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
        }
    }

    private var adjustTimerButton: some View {
        Button {
            onOpenCapture(.editActiveSleep)
        } label: {
            Text(l10n.sleepAdjustStartAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    private var discardTimerButton: some View {
        Button {
            Task { await store.discardSleep() }
        } label: {
            Text(l10n.sleepDiscardTimerAction)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.warningAccent)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(store.isSubmitting)
    }

    // MARK: - Active Dual-Side Nursing Strip

    private func activeFeedStrip(
        draft: ActiveFeedDraft,
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> some View {
        let monotonic = store.currentMonotonicSample()
        let counts = draft.elapsedSeconds(at: now, monotonic: monotonic)
        let activeSeconds = draft.activeSide == .right ? counts.right : counts.left
        let activeClockText = formatMS(activeSeconds)
        let totalClockText = formatMS(counts.total)
        let startedClock = SerbianFormatter.formatClock24(draft.startedAtUtc, in: tz)
        let activeSideTitle = draft.activeSide == .right ? l10n.sideRight : l10n.sideLeft
        let otherSide: BreastSide = draft.activeSide == .right ? .left : .right
        let otherSideTitle = otherSide == .right ? l10n.sideRight : l10n.sideLeft
        let spokenTotal = SerbianFormatter.formatDuration(seconds: TimeInterval(counts.total), locale: locale)

        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    activeFeedHeaderMeta(
                        startedClock: startedClock,
                        activeSideTitle: activeSideTitle,
                        isPaused: draft.isPaused
                    )
                    activeFeedTimerReadout(
                        activeSideTitle: activeSideTitle,
                        activeClockText: activeClockText,
                        totalClockText: totalClockText,
                        spokenTotal: spokenTotal
                    )
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    activeFeedHeaderMeta(
                        startedClock: startedClock,
                        activeSideTitle: activeSideTitle,
                        isPaused: draft.isPaused
                    )
                    Spacer(minLength: NotebookSpacing.xs)
                    activeFeedTimerReadout(
                        activeSideTitle: activeSideTitle,
                        activeClockText: activeClockText,
                        totalClockText: totalClockText,
                        spokenTotal: spokenTotal
                    )
                }
            }

            if draft.hasClockRollback(at: now, monotonic: monotonic) {
                noticeStrip(text: l10n.feedClockRollbackNotice)
            } else if draft.isLongRunning(at: now, monotonic: monotonic) {
                noticeStrip(text: l10n.feedLongRunningNotice)
            }

            Button {
                Task { _ = await store.stopFeedTimer() }
            } label: {
                Text(l10n.feedSaveNursingAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .disabled(store.isSubmitting)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                    pauseFeedButton(isPaused: draft.isPaused)
                    discardFeedButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    switchFeedSideButton(otherSide: otherSide, otherSideTitle: otherSideTitle)
                    pauseFeedButton(isPaused: draft.isPaused)
                    discardFeedButton
                }
            }
        }
        .nurseryCard(palette: palette, strokeColor: palette.accent)
    }

    private func activeFeedHeaderMeta(
        startedClock: String,
        activeSideTitle: String,
        isPaused: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Label(
                isPaused ? "\(l10n.feedInProgressTitle) · \(l10n.feedPausedBadge)" : l10n.feedInProgressTitle,
                systemImage: "drop.fill"
            )
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.accent)

            Text("\(l10n.sleepStartedAtPrefix) \(startedClock) · \(activeSideTitle)")
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
        }
    }

    private func activeFeedTimerReadout(
        activeSideTitle: String,
        activeClockText: String,
        totalClockText: String,
        spokenTotal: String
    ) -> some View {
        VStack(alignment: dynamicTypeSize.isAccessibilitySize ? .leading : .trailing, spacing: NotebookSpacing.xxs) {
            Text("\(activeSideTitle): \(activeClockText)")
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
            Text("\(l10n.feedTotalLabel): \(totalClockText)")
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(activeSideTitle): \(activeClockText), \(l10n.feedTotalLabel): \(totalClockText)")
        .accessibilityValue(spokenTotal)
    }

    private func switchFeedSideButton(otherSide: BreastSide, otherSideTitle: String) -> some View {
        Button {
            Task { _ = await store.switchFeedTimerSide(to: otherSide) }
        } label: {
            Text("\(l10n.feedSwitchToSidePrefix) \(otherSideTitle)")
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)
    }

    private func pauseFeedButton(isPaused: Bool) -> some View {
        Button {
            Task { _ = await store.togglePauseFeedTimer() }
        } label: {
            Text(isPaused ? l10n.feedResumeAction : l10n.feedPauseAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: isPaused,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)
    }

    private var discardFeedButton: some View {
        Button {
            Task { await store.discardFeedTimer() }
        } label: {
            Text(l10n.feedDiscardTimerAction)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.warningAccent)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .background(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
        .disabled(store.isSubmitting)
    }

    private func noticeStrip(text: String) -> some View {
        HStack(alignment: .top, spacing: NotebookSpacing.xs) {
            Image(systemName: "clock.badge.exclamationmark")
                .foregroundStyle(palette.warningAccent)
            Text(text)
                .font(.footnote)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(palette.elevatedSurface)
        )
    }

    // MARK: - Shared Ledger (`Poslednji zapisi`)

    private func ledgerSection(
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.homeLedgerTitle)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ledgerRow(
                    categoryTitle: l10n.actionFeed,
                    icon: "drop",
                    emptyText: l10n.homeEmptyFeed,
                    event: store.home.lastFeed,
                    now: now,
                    tz: tz,
                    locale: locale,
                    extraFooter: store.home.lastBreastSideMemory.map { mem in
                        "\(l10n.feedLastSideMemory) \(l10n.sideName(mem.side))"
                    }
                )

                NotebookHairlineDivider(palette: palette)

                ledgerRow(
                    categoryTitle: l10n.actionDiaper,
                    icon: "leaf",
                    emptyText: l10n.homeEmptyDiaper,
                    event: store.home.lastDiaper,
                    now: now,
                    tz: tz,
                    locale: locale,
                    extraFooter: nil
                )

                NotebookHairlineDivider(palette: palette)

                ledgerRow(
                    categoryTitle: l10n.actionSleep,
                    icon: "moon.zzz",
                    emptyText: l10n.homeEmptySleep,
                    event: store.home.lastCompletedSleep,
                    now: now,
                    tz: tz,
                    locale: locale,
                    extraFooter: nil
                )
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    private func ledgerRow(
        categoryTitle: String,
        icon: String,
        emptyText: String,
        event: BabyEvent?,
        now: Date,
        tz: TimeZone,
        locale: AppLocale,
        extraFooter: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xs) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                Text(categoryTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
            }

            if let event {
                let recordedTimestamp = SerbianFormatter.formatObservationTime(
                    event,
                    now: now,
                    displayTimeZone: tz,
                    locale: locale
                )
                let freshness = NotebookFormatting.recentRelativeFreshness(
                    for: event,
                    now: now,
                    locale: locale
                )

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        Text(recordedTimestamp)
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryText)

                        if let freshness {
                            Text(freshness)
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                } else {
                    HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                        Text(recordedTimestamp)
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(palette.primaryText)

                        if let freshness {
                            Text("· \(freshness)")
                                .font(.subheadline)
                                .monospacedDigit()
                                .foregroundStyle(palette.secondaryText)
                        }
                    }
                }

                Text(SerbianFormatter.formatEventSummary(
                    event,
                    locale: locale,
                    volumeUnit: store.babyProfile.volumeUnit
                ))
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

                if let extraFooter {
                    Text(extraFooter)
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .padding(.top, NotebookSpacing.xxs)
                }
            } else {
                Text(emptyText)
                    .font(.body)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
        .accessibilityElement(children: .combine)
    }

    // MARK: - Core 52pt Action Stack

    private var actionStack: some View {
        VStack(spacing: NotebookSpacing.sm) {
            Button {
                onOpenCapture(.feed)
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: "drop.fill")
                    Text(l10n.actionFeed)
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .accessibilityIdentifier("home.action.feed")

            Button {
                onOpenCapture(.diaper)
            } label: {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: "leaf")
                        .foregroundStyle(palette.accent)
                    Text(l10n.actionDiaper)
                    Spacer(minLength: 0)
                }
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .accessibilityIdentifier("home.action.diaper")

            Button {
                onOpenCapture(store.home.activeSleep != nil ? .editActiveSleep : .sleep)
            } label: {
                let secondaryText = store.home.activeSleep == nil
                    ? l10n.sleepModeTimer
                    : l10n.sleepAdjustStartAction

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        HStack(spacing: NotebookSpacing.sm) {
                            Image(systemName: "moon.zzz")
                                .foregroundStyle(palette.accent)
                            Text(l10n.actionSleep)
                        }
                        Text(secondaryText)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryText)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        Image(systemName: "moon.zzz")
                            .foregroundStyle(palette.accent)
                        Text(l10n.actionSleep)
                        Spacer(minLength: NotebookSpacing.xs)
                        Text(secondaryText)
                            .font(.subheadline)
                            .foregroundStyle(palette.secondaryText)
                    }
                }
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .accessibilityIdentifier("home.action.sleep")
        }
    }

    // MARK: - Below-the-Fold Optional Companion: Dnevna nega & Vreme na stomaku

    private func careAndMovementSection(
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> some View {
        let pinned = store.pinnedCareItems

        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            if !pinned.isEmpty {
                HStack(alignment: .center, spacing: NotebookSpacing.xs) {
                    Text(l10n.careSectionTitle)
                        .font(.headline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .accessibilityAddTraits(.isHeader)

                    Spacer(minLength: NotebookSpacing.xs)

                    Button {
                        onOpenUtility(.careManagement)
                    } label: {
                        Text(l10n.careManageItems)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.accent)
                            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }

                VStack(spacing: 0) {
                    ForEach(Array(pinned.enumerated()), id: \.element.id) { index, item in
                        if index > 0 {
                            NotebookHairlineDivider(palette: palette)
                        }
                        pinnedCareRow(item: item, now: now, tz: tz, locale: locale)
                    }

                    if store.preferences.showTummyTimeOnHome {
                        NotebookHairlineDivider(palette: palette)
                        tummyTimeRow(now: now, tz: tz, locale: locale)
                    }
                }
                .notebookLedgerSurface(palette: palette)

                Text("\(l10n.carePrivacyBadge) · \(l10n.careDisclaimer)")
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                VStack(spacing: 0) {
                    Button {
                        onOpenUtility(.careManagement)
                    } label: {
                        HStack(spacing: NotebookSpacing.xs) {
                            Image(systemName: "cross.case")
                                .foregroundStyle(palette.secondaryText)
                            Text(store.activeCareItems.isEmpty
                                ? l10n.careOptionalAddPrompt
                                : "\(l10n.careSectionTitle) · \(l10n.careManageItems)")
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(palette.secondaryText)
                                .multilineTextAlignment(.leading)
                            Spacer(minLength: NotebookSpacing.xs)
                            Image(systemName: "chevron.right")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(palette.secondaryText)
                        }
                        .padding(NotebookSpacing.md)
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                    }
                    .buttonStyle(.plain)

                    if store.preferences.showTummyTimeOnHome {
                        NotebookHairlineDivider(palette: palette)
                        tummyTimeRow(now: now, tz: tz, locale: locale)
                    }
                }
                .notebookLedgerSurface(palette: palette)
            }
        }
    }

    private func pinnedCareRow(
        item: CareItem,
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> some View {
        let latest = store.latestCareEntryByItemId[item.id]
        let lastLabel: String
        if let latest {
            let timestamp = NotebookFormatting.formatObservationTimestamp(
                for: latest.recordedAtUtc,
                enteredUtcOffsetSeconds: latest.enteredUtcOffsetSeconds,
                now: now,
                displayTimeZone: tz,
                locale: locale
            )
            if let freshness = NotebookFormatting.recentRelativeFreshness(for: latest.recordedAtUtc, now: now, locale: locale) {
                lastLabel = "\(l10n.careLastEntryPrefix) \(timestamp) · \(freshness)"
            } else {
                lastLabel = "\(l10n.careLastEntryPrefix) \(timestamp)"
            }
        } else {
            lastLabel = l10n.careNoEntriesYet
        }

        let logButton = Button {
            Task {
                let result = await store.logCareEntry(itemId: item.id, offset: .now)
                if case .failure(let error) = result,
                   case CareValidationError.recentDuplicateEntry = error {
                    duplicateConfirmItem = item
                }
            }
        } label: {
            Text(l10n.careActionButtonTitle(item.actionVerb))
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: true,
                accent: palette.accent
            )
        )

        let customButton = Button {
            customCareLogItem = item
        } label: {
            Text(l10n.offsetCustom)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(item.name)
                .font(.headline.weight(.medium))
                .foregroundStyle(palette.primaryText)

            Text(lastLabel)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    logButton
                    customButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    logButton
                    customButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    private func tummyTimeRow(
        now: Date,
        tz: TimeZone,
        locale: AppLocale
    ) -> some View {
        let subtitle: String?
        if let todayMins = store.home.todayTummyTimeMinutes, todayMins > 0 {
            subtitle = "\(l10n.tummyTimeTodayPrefix) \(todayMins) min"
        } else if let last = store.home.lastTummyTime {
            subtitle = SerbianFormatter.formatObservationTime(last, now: now, displayTimeZone: tz, locale: locale)
        } else {
            subtitle = nil
        }

        let quickButton = Button {
            Task { _ = await store.logTummyTime(offset: .now, durationMinutes: 3) }
        } label: {
            Text(l10n.tummyTimeQuickAdd)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)

        let customButton = Button {
            showCustomTummySheet = true
        } label: {
            Text(l10n.offsetCustom)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .disabled(store.isSubmitting)

        return Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    tummyTimeLabelBlock(subtitle: subtitle)
                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        quickButton
                        customButton
                    }
                }
            } else {
                HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                    tummyTimeLabelBlock(subtitle: subtitle)
                    Spacer(minLength: NotebookSpacing.xs)
                    quickButton
                    customButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(NotebookSpacing.md)
    }

    private func tummyTimeLabelBlock(subtitle: String?) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.tummyTimeTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.primaryText)

            if let subtitle {
                Text(subtitle)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
            }
        }
    }

    // MARK: - Collapsible Brain Micro-Insight

    private func brainMicroInsightCard(locale: AppLocale) -> some View {
        let insights = store.contextualInsights
        let safeIndex = ((insightIndex % insights.count) + insights.count) % insights.count
        let insight = insights[safeIndex]

        return DisclosureGroup(isExpanded: $isBrainInsightExpanded) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Text(insight.contextBadge(for: locale))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.accent)

                Text(insight.title(for: locale))
                    .font(.headline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(insight.body(for: locale))
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)

                Text("\(insight.researcher(for: locale)) · \(insight.institution(for: locale))")
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        nextInsightButton(totalCount: insights.count)
                        readScienceButton(articleId: insight.articleId)
                    }
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        nextInsightButton(totalCount: insights.count)
                        Spacer(minLength: NotebookSpacing.xs)
                        readScienceButton(articleId: insight.articleId)
                    }
                }
            }
            .padding(.top, NotebookSpacing.sm)
        } label: {
            Text(l10n.brainInsightSectionTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isBrainInsightExpanded)
    }

    private func nextInsightButton(totalCount: Int) -> some View {
        Button {
            insightIndex = (insightIndex + 1) % max(1, totalCount)
        } label: {
            Text(l10n.brainInsightNextAction)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
    }

    private func readScienceButton(articleId: ScienceArticleID) -> some View {
        Button {
            store.openScienceArticle(articleId)
        } label: {
            HStack(spacing: NotebookSpacing.xxs) {
                Text(l10n.brainInsightReadMoreAction)
                Image(systemName: "arrow.right")
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(palette.accent)
            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - Mom Support Strip

    private func momSupportStrip(note: MomSupportNote, locale: AppLocale) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            NotebookHairlineDivider(palette: palette)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(note.text(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        store.dismissMomNote()
                    } label: {
                        Text(l10n.dismissAction)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            } else {
                HStack(alignment: .top, spacing: NotebookSpacing.sm) {
                    Text(note.text(for: locale))
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)

                    Button {
                        store.dismissMomNote()
                    } label: {
                        Text(l10n.dismissAction)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                            .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(.top, NotebookSpacing.xs)
    }

    private func formatHMS(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.down)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        return String(format: "%02d:%02d:%02d", h, m, s)
    }

    private func formatMS(_ seconds: Int) -> String {
        let total = max(0, seconds)
        let m = total / 60
        let s = total % 60
        return String(format: "%02d:%02d", m, s)
    }
}

// MARK: - Custom Care Time & Tummy Time Sheets

private struct CareQuickCustomLogSheet: View {
    let item: CareItem
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @State private var minutesAgoChoice: Int? = 0
    @State private var customDate: Date
    @State private var caregiverName: String
    @State private var noteText: String = ""
    @State private var showDuplicateConfirm: Bool = false

    init(item: CareItem, store: AppStore, palette: NurseryPalette) {
        self.item = item
        self.store = store
        self.palette = palette
        self._customDate = State(initialValue: store.currentNow)
        self._caregiverName = State(initialValue: store.preferences.optionalCaregiverName ?? "")
    }

    private var l10n: L10n { store.l10n }

    private var selectedOffset: QuickTimeOffset {
        switch minutesAgoChoice {
        case 0: return .now
        case let m? where m > 0: return .minutesAgo(m)
        default: return .custom(customDate)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                    }

                    Text(item.name)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(palette.primaryText)

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)],
                        alignment: .leading,
                        spacing: NotebookSpacing.xs
                    ) {
                        offsetChip(title: l10n.offsetNow, value: 0)
                        offsetChip(title: l10n.offset5m, value: 5)
                        offsetChip(title: l10n.offset15m, value: 15)
                        offsetChip(title: l10n.offset30m, value: 30)
                        offsetChip(title: l10n.offsetCustom, value: nil)
                    }

                    if minutesAgoChoice == nil {
                        DatePicker(
                            l10n.timeSectionTitle,
                            selection: $customDate,
                            in: ...store.currentNow.addingTimeInterval(TimeInterval(CareValidator.maxFutureSkewSeconds)),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.compact)
                        .tint(palette.accent)
                        .monospacedDigit()
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.careCaregiverOptionalTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                        notebookTextField(l10n.careCaregiverOptionalTitle, text: $caregiverName, palette: palette)
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.noteOptionalTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                        notebookTextField(l10n.notePlaceholder, text: $noteText, palette: palette)
                    }

                    Button {
                        submit(bypassDuplicate: false)
                    } label: {
                        Text(l10n.careActionButtonTitle(item.actionVerb))
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.careCustomTimeTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
        .confirmationDialog(
            l10n.careDuplicateConfirmTitle,
            isPresented: $showDuplicateConfirm,
            titleVisibility: .visible
        ) {
            Button(l10n.careDuplicateConfirmAction) {
                submit(bypassDuplicate: true)
            }
            Button(l10n.cancelAction, role: .cancel) {}
        } message: {
            Text(l10n.careDuplicateConfirmBody)
        }
    }

    private func offsetChip(title: String, value: Int?) -> some View {
        Button(title) {
            minutesAgoChoice = value
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: minutesAgoChoice == value,
                accent: palette.accent
            )
        )
    }

    private func submit(bypassDuplicate: Bool) {
        Task {
            let cleanCaregiver = caregiverName.trimmingCharacters(in: .whitespacesAndNewlines)
            let cleanNote = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
            let result = await store.logCareEntry(
                itemId: item.id,
                offset: selectedOffset,
                loggedByName: cleanCaregiver.isEmpty ? nil : cleanCaregiver,
                note: cleanNote.isEmpty ? nil : cleanNote,
                bypassDuplicateGuard: bypassDuplicate
            )
            switch result {
            case .success:
                dismiss()
            case .failure(let error):
                if case CareValidationError.recentDuplicateEntry = error {
                    showDuplicateConfirm = true
                }
            }
        }
    }
}

private struct TummyTimeCustomLogSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @State private var durationMinutes: Int = 5
    @State private var minutesAgoChoice: Int? = 0
    @State private var customDate: Date
    @State private var noteText: String = ""

    init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
        self._customDate = State(initialValue: store.currentNow)
    }

    private var l10n: L10n { store.l10n }

    private var selectedOffset: QuickTimeOffset {
        switch minutesAgoChoice {
        case 0: return .now
        case let m? where m > 0: return .minutesAgo(m)
        default: return .custom(customDate)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.tummyTimeMinutesLabel)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)

                        Stepper(
                            value: $durationMinutes,
                            in: EventValidator.minTummyTimeMinutes...EventValidator.maxTummyTimeMinutes,
                            step: 1
                        ) {
                            Text("\(durationMinutes) min")
                                .font(.headline)
                                .monospacedDigit()
                                .foregroundStyle(palette.primaryText)
                        }
                        .padding(NotebookSpacing.md)
                        .notebookLedgerSurface(palette: palette)
                    }

                    LazyVGrid(
                        columns: [GridItem(.adaptive(minimum: 98), spacing: NotebookSpacing.xs)],
                        alignment: .leading,
                        spacing: NotebookSpacing.xs
                    ) {
                        offsetChip(title: l10n.offsetNow, value: 0)
                        offsetChip(title: l10n.offset5m, value: 5)
                        offsetChip(title: l10n.offset15m, value: 15)
                        offsetChip(title: l10n.offset30m, value: 30)
                        offsetChip(title: l10n.offsetCustom, value: nil)
                    }

                    if minutesAgoChoice == nil {
                        DatePicker(
                            l10n.timeSectionTitle,
                            selection: $customDate,
                            in: ...store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds)),
                            displayedComponents: [.date, .hourAndMinute]
                        )
                        .datePickerStyle(.compact)
                        .tint(palette.accent)
                        .monospacedDigit()
                    }

                    VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                        Text(l10n.noteOptionalTitle)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                        notebookTextField(l10n.notePlaceholder, text: $noteText, palette: palette)
                    }

                    Button {
                        Task {
                            let cleanNote = noteText.trimmingCharacters(in: .whitespacesAndNewlines)
                            let ok = await store.logTummyTime(
                                offset: selectedOffset,
                                durationMinutes: durationMinutes,
                                note: cleanNote.isEmpty ? nil : cleanNote
                            )
                            if ok { dismiss() }
                        }
                    } label: {
                        Text(l10n.saveAction)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .disabled(store.isSubmitting)
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.tummyTimeCustomTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func offsetChip(title: String, value: Int?) -> some View {
        Button(title) {
            minutesAgoChoice = value
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: minutesAgoChoice == value,
                accent: palette.accent
            )
        )
    }
}
