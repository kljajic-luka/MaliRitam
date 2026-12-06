import LittleRhythmCore
import SwiftUI

/// Tab 2 (`Ritam` / `Rhythm`) — Concept C (`ADR-034`, Spec §6.2, `FD #15`):
/// - Single 24-hour cached `Canvas` ring with shape + colour encoding (sleep arc, feed dot, diaper tick)
/// - Default `"Noćas · od 18:00"` rolling window between `21:00–07:00`, merging midnight-bridged sleep
/// - Non-scrolling 7-row linear day-picker strip below the ring (replacing horizontal day chips)
/// - Quiet history entry point (`"Svi zapisi"`), selected-day breakdown, and developmental stage context
public struct RitamView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onSegmentsSheetPresentationChanged: ((Bool) -> Void)?
    let onOpenUtility: (UtilitySheetKind) -> Void
    let onToggleTheme: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.motionClock) private var clock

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

    private func computeRingSnapshot(at currentNow: Date, monotonic: MonotonicSample?) -> RhythmConceptCSnapshot {
        RhythmConceptCBuilder.buildSnapshot(
            mode: activeMode, events: store.history, activeSleep: store.home.activeSleep, now: currentNow,
            timeZone: timeZone, babyId: store.preferences.activeBabyId, monotonic: monotonic
        )
    }

    private var windowTitle: String {
        let dayLabel =
            selectedDay.map { RhythmDayFormatters.chipTitle(for: $0, timeZone: timeZone, locale: locale) } ?? "—"
        return l10n.ritamWindowTitle(mode: activeMode, dayLabel: dayLabel)
    }

    public var body: some View {
        TimelineView(.periodic(from: .now, by: 60.0)) { _ in
            let currentNow = store.currentNow
            let monotonic = store.currentMonotonicSample()
            let rows = computeStripRows(at: currentNow, monotonic: monotonic)
            let snapshot = computeRingSnapshot(at: currentNow, monotonic: monotonic)
            scrollBody(rows: rows, snapshot: snapshot, currentNow: currentNow)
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
                l10n: l10n,
                palette: palette,
                locale: locale,
                now: now,
                timeZone: timeZone,
                onGoHome: {
                    segmentsSheetDay = nil
                    store.selectedTab = .home
                }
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
        rows: [RhythmStripDayRow], snapshot: RhythmConceptCSnapshot, currentNow: Date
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
                        daySectionContent(rows: rows, snapshot: snapshot, currentNow: currentNow)
                    }
                }
                .motion(.select, value: selectedSection)
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.top, NotebookSpacing.xs)
            .padding(.bottom, NotebookSpacing.md)
        }
    }

    private var headerRow: some View {
        let isNightCalm = MotionResolver.isNightCalm(date: now, timeZone: timeZone)
        return HStack(alignment: .center, spacing: NotebookSpacing.sm) {
            Text(l10n.rhythmClockTitle)
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: NotebookSpacing.xs)
            if primaryDayIndex > 0 {
                Button {
                    let target: RhythmConceptCDisplayMode = isNightCalm ? .tonight : .calendarDay(0)
                    let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
                    withAnimation(resolved.animation) { displayMode = target }
                    selectionHapticCount += 1
                } label: {
                    Text(l10n.ritamReturnToCurrentAction(isNightCalm: isNightCalm))
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(palette.accent)
                        .lineLimit(1)
                        .fixedSize(horizontal: true, vertical: false)
                        .padding(.horizontal, NotebookSpacing.sm)
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                        .background(Capsule().fill(palette.elevatedSurface))
                        .overlay(Capsule().strokeBorder(palette.border, lineWidth: 1))
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityIdentifier("ritam.resetToday")
            }
            Button {
                store.pendingPostcardDay = selectedDay
                store.pendingPostcardFormat = .postcard
                isShareSheetPresented = true
            } label: {
                Image(systemName: "square.and.arrow.up")
                    .font(.body.weight(.medium))
                    .foregroundStyle(palette.accent)
                    .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityLabel(l10n.rhythmShareAction)
            .accessibilityIdentifier("ritam.share")
        }
    }

    @ViewBuilder
    private func nightWindowSwitcher(currentNow: Date) -> some View {
        if MotionResolver.isNightCalm(date: currentNow, timeZone: timeZone), primaryDayIndex == 0 {
            let layout =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
                : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
            layout {
                nightWindowPill(mode: .tonight, title: l10n.ritamWindowTonight, identifier: "ritam.window.tonight")
                nightWindowPill(
                    mode: .calendarDay(0), title: l10n.ritamWindowToday, identifier: "ritam.window.today")
            }
            .accessibilityElement(children: .contain)
            .accessibilityLabel(l10n.ritamWindowSwitchAccessibilityLabel)
        }
    }

    private func nightWindowPill(mode: RhythmConceptCDisplayMode, title: String, identifier: String) -> some View {
        let isSelected = activeMode == mode
        return Button {
            guard activeMode != mode else { return }
            let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
            withAnimation(resolved.animation) { displayMode = mode }
            selectionHapticCount += 1
        } label: {
            Text(title)
                .font(.footnote.weight(isSelected ? .semibold : .medium))
                .foregroundStyle(isSelected ? palette.onAccentText : palette.primaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.sm)
                .padding(.vertical, NotebookSpacing.xs)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .background(Capsule().fill(isSelected ? palette.accent : palette.elevatedSurface))
                .overlay(Capsule().strokeBorder(isSelected ? Color.clear : palette.border, lineWidth: 1))
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private func heroRingSection(snapshot: RhythmConceptCSnapshot) -> some View {
        VStack(spacing: NotebookSpacing.sm) {
            RhythmRadialClockView(
                snapshot: snapshot,
                windowTitle: windowTitle,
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

            if snapshot.totalSleepMinutes > 0 || snapshot.activeSleepStartedAtUtc != nil {
                Text(l10n.ritamSplitSummaryLine(snapshot: snapshot, timeZone: timeZone))
                    .font(.number(.subheadline, weight: .medium))
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
            }

            RhythmConceptCLegendRow(palette: palette, l10n: l10n)
                .frame(maxWidth: .infinity, alignment: .center)
        }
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
        let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
        withAnimation(resolved.animation) { displayMode = nextMode }
        selectionHapticCount += 1
        Task { await store.markRitamConceptCHintSeen() }
    }

    @ViewBuilder
    private func daySectionContent(
        rows: [RhythmStripDayRow], snapshot: RhythmConceptCSnapshot, currentNow: Date
    ) -> some View {
        headerRow
        nightWindowSwitcher(currentNow: currentNow)
        heroRingSection(snapshot: snapshot)
        if !rows.contains(where: \.hasAnyRecords) {
            EmptyStateView(
                state: .sleeping,
                title: l10n.rhythmEmptyTitle,
                message: l10n.rhythmEmptyBody,
                palette: palette,
                actionTitle: l10n.goToHomeAction,
                compact: true
            ) {
                store.selectedTab = .home
            }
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
        historyEntryPoint
        RhythmSelectedDayBreakdown(
            selectedDay: selectedDay,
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
