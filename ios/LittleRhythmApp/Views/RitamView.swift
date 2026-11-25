import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Tab 2 (`Ritam` / `Rhythm`):
/// - Hero 24-hour concentric 7-day radial clock (`RhythmRadialClockView`) with ADR-024 `draw` arc motion
/// - Custom horizontal `>= 44 pt` day strip with sliding `matchedGeometryEffect` pill + selection haptic
/// - Tap center summary -> accessible `RhythmDaySegmentsSheet` listing that day's segments
/// - Selected-day factual breakdown, 0–12m developmental sleep stage timeline, and 7-day Swift `Charts`
public struct RitamView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @State private var selectedDayIndex: Int = 0
    @State private var segmentsSheetDay: RhythmDaySummary?
    @State private var segmentsOpenHapticCount: Int = 0

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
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

    private func pick(_ serbian: String, _ english: String) -> String {
        locale == .srLatn ? serbian : english
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                clockSection
                if !hasAnyRecordedData {
                    RhythmSparseEmptyBanner(l10n: store.l10n, palette: palette)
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
        }
        .onChange(of: days.count) { _, newCount in
            if newCount > 0 && selectedDayIndex >= newCount { selectedDayIndex = 0 }
        }
    }

    // MARK: - 1. Hero 24-Hour Radial Clock

    private var clockSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(store.l10n.rhythmClockTitle)
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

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
                        RhythmLegendItem(color: palette.chartDaySleep, title: pick("Dan", "Day")),
                        RhythmLegendItem(color: palette.chartNightSleep, title: pick("Noć", "Night")),
                        RhythmLegendItem(color: palette.chartFeedMarker, title: pick("Hranjenje", "Feed")),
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

/// Calm sparse-data notice shown only when all 7 days have zero recorded entries.
/// Reserves an accessibility-hidden sleeping-hedgehog slot (assets land in Session 11).
private struct RhythmSparseEmptyBanner: View {
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var assetName: String {
        palette.resolvedTheme == .night ? "mascot_sleeping_night" : "mascot_sleeping_day"
    }

    private var hasMascotAsset: Bool {
        #if canImport(UIKit)
        return UIImage(named: assetName) != nil
        #else
        return false
        #endif
    }

    var body: some View {
        HStack(alignment: .center, spacing: NotebookSpacing.md) {
            if !dynamicTypeSize.isAccessibilitySize {
                Group {
                    if hasMascotAsset {
                        Image(assetName).resizable().scaledToFit()
                    } else {
                        ZStack {
                            Circle().fill(palette.tintSleep)
                            Image(systemName: "moon.zzz.fill")
                                .font(.title3.weight(.regular)).symbolRenderingMode(.hierarchical)
                                .foregroundStyle(palette.tintSleepInk)
                        }
                    }
                }
                .frame(width: 52, height: 52).allowsHitTesting(false).accessibilityHidden(true)
            }

            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(l10n.rhythmEmptyTitle)
                    .titleRounded(.subheadline, weight: .semibold).foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text(l10n.rhythmEmptyBody)
                    .font(.footnote).foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(NotebookSpacing.md)
        .notebookLedgerSurface(palette: palette)
        .accessibilityElement(children: .combine)
    }
}
