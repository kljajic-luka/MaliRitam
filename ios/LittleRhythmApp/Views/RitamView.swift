import LittleRhythmCore
import SwiftUI

/// Tab 2 (`Ritam` / `Rhythm`):
/// - 24-hour concentric 7-day radial clock (`RhythmRadialClockView`)
/// - Scrollable `>= 44 pt` day-selector chips + selected-day factual breakdown
/// - 0–12m developmental sleep stage timeline (highlighted only when age/stage is configured)
/// - Three native Swift `Charts` 7-day factual pattern charts (zero target bands or goal lines)
public struct RitamView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @State private var selectedDayIndex: Int = 0

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var locale: AppLocale { store.preferences.preferredLocale }
    private var now: Date { store.currentNow }
    private var timeZone: TimeZone { store.currentTimeZone }
    private var days: [RhythmDaySummary] { store.rhythmDays }
    private var chronologicalDays: [RhythmDaySummary] { Array(days.reversed()) }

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
                RhythmDaySelectorStrip(
                    days: days,
                    selectedDayIndex: $selectedDayIndex,
                    clampedSelectedIndex: clampedSelectedIndex,
                    palette: palette,
                    locale: locale,
                    now: now,
                    timeZone: timeZone
                )
                RhythmSelectedDayBreakdown(
                    selectedDay: selectedDay,
                    volumeUnit: store.babyProfile.volumeUnit,
                    tummyTimeTitle: store.l10n.tummyTimeTitle,
                    palette: palette,
                    locale: locale,
                    now: now,
                    timeZone: timeZone
                )
                RhythmStageTimeline(
                    activeStage: store.developmentalStage,
                    palette: palette,
                    locale: locale
                )
                RhythmWeeklyChartsSection(
                    chronologicalDays: chronologicalDays,
                    selectedDay: selectedDay,
                    volumeUnit: store.babyProfile.volumeUnit,
                    palette: palette,
                    locale: locale,
                    timeZone: timeZone
                )
                footerDisclaimer
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .background(palette.background)
        .onChange(of: days.count) { _, newCount in
            if newCount > 0 && selectedDayIndex >= newCount {
                selectedDayIndex = 0
            }
        }
    }

    // MARK: - 1. 24-Hour Radial Clock

    private var clockSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(store.l10n.rhythmClockTitle)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: NotebookSpacing.md) {
                RhythmRadialClockView(
                    days: days,
                    selectedDayIndex: $selectedDayIndex,
                    palette: palette,
                    locale: locale,
                    now: now,
                    timeZone: timeZone
                )
                .frame(maxWidth: .infinity)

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
