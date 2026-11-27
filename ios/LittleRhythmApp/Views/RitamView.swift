import LittleRhythmCore
import SwiftUI

/// Tab 2 (`Ritam` / `Rhythm`):
/// - Hero 24-hour concentric 7-day radial clock (`RhythmRadialClockView`) with ADR-024 `draw` arc motion
/// - Custom horizontal `>= 44 pt` day strip with sliding `matchedGeometryEffect` pill + selection haptic
/// - Tap center summary -> accessible `RhythmDaySegmentsSheet` listing that day's segments
/// - Selected-day factual breakdown, 0–12m developmental sleep stage timeline, and 7-day Swift `Charts`
public struct RitamView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onSegmentsSheetPresentationChanged: ((Bool) -> Void)?

    @State private var selectedDayIndex: Int = 0
    @State private var segmentsSheetDay: RhythmDaySummary?
    @State private var isShareSheetPresented: Bool = false
    @State private var segmentsOpenHapticCount: Int = 0

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onSegmentsSheetPresentationChanged: ((Bool) -> Void)? = nil
    ) {
        self.store = store
        self.palette = palette
        self.onSegmentsSheetPresentationChanged = onSegmentsSheetPresentationChanged
    }

    private var locale: AppLocale { store.preferences.preferredLocale }
    private var now: Date { store.currentNow }
    private var timeZone: TimeZone { store.currentTimeZone }
    private var days: [RhythmDaySummary] { store.rhythmDays }
    private var chronologicalDays: [RhythmDaySummary] { Array(days.reversed()) }
    private var hasAnyRecordedData: Bool { days.contains(where: \.hasAnyRecords) }

    private var clampedSelectedIndex: Int {
        guard !days.isEmpty else { return 0 }
        return min(max(0, selectedDayIndex), days.count - 1)
    }

    private var selectedDay: RhythmDaySummary? {
        guard !days.isEmpty else { return nil }
        return days[clampedSelectedIndex]
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                clockSection
                if !hasAnyRecordedData {
                    EmptyStateView(
                        state: .sleeping,
                        title: store.l10n.rhythmEmptyTitle,
                        message: store.l10n.rhythmEmptyBody,
                        palette: palette,
                        compact: true
                    )
                }
                RhythmDaySelectorStrip(
                    days: days, selectedDayIndex: $selectedDayIndex, clampedSelectedIndex: clampedSelectedIndex,
                    palette: palette, locale: locale, now: now, timeZone: timeZone
                )
                RhythmSelectedDayBreakdown(
                    selectedDay: selectedDay, volumeUnit: store.babyProfile.volumeUnit,
                    tummyTimeTitle: store.l10n.tummyTimeTitle, palette: palette,
                    locale: locale, now: now, timeZone: timeZone
                )
                RhythmStageTimeline(activeStage: store.developmentalStage, palette: palette, locale: locale)
                RhythmWeeklyChartsSection(
                    chronologicalDays: chronologicalDays, selectedDay: selectedDay,
                    volumeUnit: store.babyProfile.volumeUnit, palette: palette, locale: locale, timeZone: timeZone
                )
                footerDisclaimer
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .background(palette.background)
        .haptic(.selection, trigger: segmentsOpenHapticCount)
        .sheet(item: $segmentsSheetDay) { day in
            RhythmDaySegmentsSheet(
                day: day, l10n: store.l10n, palette: palette, locale: locale, now: now, timeZone: timeZone
            )
            .presentationDetents([.medium, .large])
            .presentationBackground(palette.background)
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
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .presentationBackground(palette.background)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
        }
        .onChange(of: days.count) { _, newCount in
            if newCount > 0 && selectedDayIndex >= newCount { selectedDayIndex = 0 }
        }
    }

    // MARK: - 1. Hero 24-Hour Radial Clock

    private var clockSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            HStack(alignment: .center, spacing: NotebookSpacing.sm) {
                Text(store.l10n.rhythmClockTitle)
                    .titleRounded(.headline, weight: .semibold)
                    .foregroundStyle(palette.primaryText)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: NotebookSpacing.xs)
                Button {
                    store.pendingPostcardDay = selectedDay
                    store.pendingPostcardFormat = .sticker
                    isShareSheetPresented = true
                } label: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.body.weight(.medium))
                        .foregroundStyle(palette.accent)
                        .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle())
                .accessibilityLabel(store.l10n.rhythmShareAction)
                .accessibilityIdentifier("ritam.share")
            }

            VStack(spacing: NotebookSpacing.md) {
                RhythmRadialClockView(
                    days: days, selectedDayIndex: $selectedDayIndex, palette: palette,
                    locale: locale, l10n: store.l10n, now: now, timeZone: timeZone,
                    onTapCenterSummary: {
                        if let day = selectedDay {
                            segmentsOpenHapticCount += 1
                            segmentsSheetDay = day
                        }
                    }
                )
                .frame(maxWidth: .infinity)
                .padding(.horizontal, NotebookSpacing.xs)

                NotebookHairlineDivider(palette: palette)

                RhythmLegendRow(
                    items: [
                        RhythmLegendItem(color: palette.chartDaySleep, title: store.l10n.rhythmSegmentsDayTag),
                        RhythmLegendItem(color: palette.chartNightSleep, title: store.l10n.rhythmSegmentsNightTag),
                        RhythmLegendItem(color: palette.chartFeedMarker, title: store.l10n.actionFeed),
                    ],
                    palette: palette
                )
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.bottom, NotebookSpacing.md)
            }
            .padding(.top, NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
        }
    }

    // MARK: - 6. Footer Disclaimer

    private var footerDisclaimer: some View {
        Text(store.l10n.rhythmDisclaimer)
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .lineSpacing(3)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, NotebookSpacing.xs)
    }
}
