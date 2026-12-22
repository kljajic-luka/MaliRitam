import LittleRhythmCore
import SwiftUI

/// Tab 2 (`Ritam` / `Rhythm`): the Still Water dial (`FD #32`, `FL-R1`) on Concept C (`ADR-034`, Spec §6.2, `FD #15`):
/// - Arrows to other days above the ring, with sharing; arrows to the entries of the day below it
/// - Default `"Noćas · od 18:00"` rolling window between `21:00–07:00`, merging midnight-bridged sleep
/// - Seven day rows from midnight to midnight, and the night, day and longest line under them
/// - Quiet history entry point (`"Svi zapisi"`), selected-day breakdown, and developmental stage context
public struct RitamView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onSegmentsSheetPresentationChanged: ((Bool) -> Void)?
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onToggleTheme: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var selectedSection: RitamSection = .day
    @State private var displayMode: RhythmConceptCDisplayMode?
    @State private var segmentsSheetDay: RhythmDaySummary?
    @State private var isShareSheetPresented: Bool = false
    @State private var selectionHapticCount: Int = 0

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onSegmentsSheetPresentationChanged: ((Bool) -> Void)? = nil,
        onOpenUtility: @escaping (UtilitySheetKind) -> Void = { _ in },
        onToggleTheme: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.onSegmentsSheetPresentationChanged = onSegmentsSheetPresentationChanged
        self.onOpenUtility = onOpenUtility
        self.onToggleTheme = onToggleTheme
    }

    private var locale: AppLocale { store.preferences.preferredLocale }
    private var l10n: L10n { store.l10n }
    private var now: Date { store.currentNow }
    private var timeZone: TimeZone { store.currentTimeZone }
    private var days: [RhythmDaySummary] { store.rhythmDays }
    private var activeMode: RhythmConceptCDisplayMode {
        displayMode ?? RhythmConceptCBuilder.defaultMode(now: now, timeZone: timeZone)
    }
    private var primaryDayIndex: Int {
        switch activeMode {
        case .tonight: return 0
        case .calendarDay(let index): return days.isEmpty ? 0 : min(max(0, index), days.count - 1)
        }
    }
    private var selectedDay: RhythmDaySummary? {
        days.indices.contains(primaryDayIndex) ? days[primaryDayIndex] : nil
    }
    private func computeStripRows(at currentNow: Date, monotonic: MonotonicSample?) -> [RhythmStripDayRow] {
        RhythmConceptCBuilder.buildStripRows(
            events: store.history, activeSleep: store.home.activeSleep, now: currentNow, timeZone: timeZone,
            babyId: store.preferences.activeBabyId, monotonic: monotonic
        )
    }

    private func computeRingSnapshot(
        _ mode: RhythmConceptCDisplayMode, at currentNow: Date, monotonic: MonotonicSample?
    ) -> RhythmConceptCSnapshot {
        RhythmConceptCBuilder.buildSnapshot(
            mode: mode, events: store.history, activeSleep: store.home.activeSleep, now: currentNow,
            timeZone: timeZone, babyId: store.preferences.activeBabyId, monotonic: monotonic
        )
    }

    private func windowTitle(_ mode: RhythmConceptCDisplayMode) -> String {
        switch mode {
        case .tonight: return l10n.ritamWindowTonight
        case .calendarDay(0): return l10n.ritamWindowToday
        case .calendarDay(let index):
            guard days.indices.contains(index) else { return "—" }
            return RhythmDayFormatters.chipTitle(for: days[index], timeZone: timeZone, locale: locale)
        }
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 60.0)) { _ in
            let currentNow = store.currentNow
            let monotonic = store.currentMonotonicSample()
            let rows = computeStripRows(at: currentNow, monotonic: monotonic)
            let snapshot = computeRingSnapshot(activeMode, at: currentNow, monotonic: monotonic)
            // Tonight spans two days, and the card below the rows is about one.
            let day =
                activeMode == .tonight
                ? computeRingSnapshot(.calendarDay(0), at: currentNow, monotonic: monotonic) : snapshot
            scrollBody(rows: rows, snapshot: snapshot, day: day, currentNow: currentNow)
        }
        .ritamCanvasBackground(palette: palette)
        .haptic(.selection, trigger: selectionHapticCount, enabled: store.preferences.hapticsEnabled)
        .onAppear {
            if displayMode == nil {
                displayMode = RhythmConceptCBuilder.defaultMode(now: now, timeZone: timeZone)
            }
            consumePendingWeeklyOpen()
        }
        .onChange(of: store.pendingOpenWeeklyCompare) { _, _ in
            consumePendingWeeklyOpen()
        }
        .sheet(item: $segmentsSheetDay) { day in
            RhythmDaySegmentsSheet(
                day: day,
                sleepMinutes: computeRingSnapshot(
                    .calendarDay(day.dayIndex), at: now, monotonic: store.currentMonotonicSample()
                ).totalSleepMinutes,
                l10n: l10n, palette: palette, locale: locale, now: now, timeZone: timeZone
            )
            .presentationDetents([.medium, .large])
            .ritamSheetPresentation(palette: palette)
            .hapticsEnabled(store.preferences.hapticsEnabled)
            .motionClock(store.clock)
        }
        .onChange(of: segmentsSheetDay) { _, nextDay in
            onSegmentsSheetPresentationChanged?(nextDay != nil || isShareSheetPresented)
        }
        .onChange(of: isShareSheetPresented) { _, presented in
            onSegmentsSheetPresentationChanged?(segmentsSheetDay != nil || presented)
        }
        .sheet(isPresented: $isShareSheetPresented) {
            FamilyPostcardSheet(store: store, palette: palette)
                .ritamSheetPresentation(palette: palette)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
        }
    }

    private func scrollBody(
        rows: [RhythmStripDayRow], snapshot: RhythmConceptCSnapshot, day: RhythmConceptCSnapshot, currentNow: Date
    ) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                RitamTabHeader(
                    title: l10n.tabRhythm,
                    l10n: l10n,
                    palette: palette,
                    onToggleTheme: onToggleTheme,
                    onOpenUtility: onOpenUtility
                )
                RitamSectionSwitcher(selection: $selectedSection, l10n: l10n, palette: palette)
                Group {
                    if selectedSection == .thisWeek {
                        WeekCompareView(
                            report: store.weeklyChangeReport(at: currentNow),
                            l10n: l10n,
                            palette: palette,
                            now: currentNow,
                            timeZone: timeZone
                        )
                    } else {
                        daySectionContent(rows: rows, snapshot: snapshot, day: day, currentNow: currentNow)
                    }
                }
                .motion(.select, value: selectedSection)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs)
            .padding(.bottom, NotebookSpacing.md)
        }
    }

    private func dial(_ snapshot: RhythmConceptCSnapshot) -> some View {
        RhythmRadialClockView(
            snapshot: snapshot,
            windowTitle: windowTitle(activeMode),
            activeSleep: store.home.activeSleep,
            volumeUnit: store.babyProfile.volumeUnit,
            palette: palette,
            locale: locale,
            l10n: l10n,
            timeZone: timeZone,
            onTapCenterSummary: {
                if let day = selectedDay {
                    selectionHapticCount += 1
                    segmentsSheetDay = day
                }
            },
            onUserInteracted: {
                Task { await store.markRitamConceptCHintSeen() }
            }
        )
        .frame(maxWidth: .infinity)
    }
}

extension RitamView {
    private var historyEntryPoint: some View {
        Button {
            store.selectedTab = .history
        } label: {
            HStack(spacing: NotebookSpacing.sm) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(l10n.ritamHistoryEntryTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                    Text(l10n.ritamHistoryEntrySubtitle)
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: NotebookSpacing.xs)
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.secondaryText)
                    .accessibilityHidden(true)
            }
            .padding(NotebookSpacing.md)
            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            .ritamCardSurface(palette: palette)
            .contentShape(RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier("ritam.openHistory")
    }

    private var footerDisclaimer: some View {
        Text(l10n.rhythmDisclaimer)
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, NotebookSpacing.xs)
    }

    private func handleSelectDay(_ dayIndex: Int) {
        let nextMode: RhythmConceptCDisplayMode
        let isNightCalm = MotionResolver.isNightCalm(date: now, timeZone: timeZone)
        if dayIndex == 0 && isNightCalm {
            nextMode = activeMode == .tonight ? .calendarDay(0) : .tonight
        } else {
            nextMode = .calendarDay(dayIndex)
        }
        show(nextMode)
        Task { await store.markRitamConceptCHintSeen() }
    }

    private func shareSelectedDay() {
        store.pendingPostcardDay = selectedDay
        store.pendingPostcardFormat = .postcard
        isShareSheetPresented = true
    }

    private func show(_ mode: RhythmConceptCDisplayMode) {
        let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
        withAnimation(palette.resolvedTheme == .night ? nil : resolved.animation) { displayMode = mode }
        selectionHapticCount += 1
    }

    @ViewBuilder
    private func daySectionContent(
        rows: [RhythmStripDayRow], snapshot: RhythmConceptCSnapshot, day: RhythmConceptCSnapshot, currentNow: Date
    ) -> some View {
        let isLargest = dynamicTypeSize.isAccessibilitySize
        VStack(spacing: isLargest ? NotebookSpacing.md : 0) {
            RitamDayRow(
                mode: activeMode,
                hasTonight: MotionResolver.isNightCalm(date: now, timeZone: timeZone) || activeMode == .tonight,
                title: windowTitle, palette: palette, l10n: l10n, onShow: show, onShare: shareSelectedDay)
            dial(snapshot)
            if isLargest { RitamSplitLine(snapshot: snapshot, palette: palette, l10n: l10n, timeZone: timeZone) }
        }
        // The arrows bring room of their own, and the day rows should start on the first screen.
        .padding(.top, -NotebookSpacing.xs).padding(.bottom, isLargest ? 0 : -NotebookSpacing.md)
        if !rows.contains(where: \.hasAnyRecords) {
            EmptyStateView(
                state: .sleeping,
                title: l10n.rhythmEmptyTitle,
                message: l10n.rhythmEmptyBody,
                palette: palette,
                compact: true
            )
        }
        NotebookHairlineDivider(palette: palette)
        RhythmConceptCDayStrip(
            rows: rows,
            spannedDayIndices: snapshot.spannedDayIndices,
            showHint: store.shouldShowRitamConceptCHint,
            palette: palette,
            locale: locale,
            l10n: l10n,
            now: currentNow,
            timeZone: timeZone,
            onSelectDay: handleSelectDay
        )
        .padding(.top, isLargest ? 0 : -NotebookSpacing.sm)
        if !isLargest {
            RitamSplitLine(snapshot: snapshot, palette: palette, l10n: l10n, timeZone: timeZone)
        }
        historyEntryPoint
        RhythmSelectedDayBreakdown(
            selectedDay: selectedDay,
            dial: day,
            volumeUnit: store.babyProfile.volumeUnit,
            tummyTimeTitle: l10n.tummyTimeTitle,
            palette: palette,
            locale: locale,
            now: currentNow,
            timeZone: timeZone
        )
        RhythmStageTimeline(activeStage: store.developmentalStage, palette: palette, locale: locale)
        footerDisclaimer
    }

    private func consumePendingWeeklyOpen() {
        guard store.pendingOpenWeeklyCompare else { return }
        selectedSection = .thisWeek
        store.pendingOpenWeeklyCompare = false
    }
}
