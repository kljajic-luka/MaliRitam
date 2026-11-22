import Charts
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
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var locale: AppLocale { store.preferences.preferredLocale }
    private var now: Date { store.currentNow }
    private var tz: TimeZone { store.currentTimeZone }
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

    private func pick(_ sr: String, _ en: String) -> String {
        locale == .srLatn ? sr : en
    }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                clockSection
                daySelectorStrip
                selectedDayBreakdownSection
                developmentalStagesSection
                sleepChartSection
                feedChartSection
                diaperChartSection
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
                    timeZone: tz
                )
                .frame(maxWidth: .infinity)

                NotebookHairlineDivider(palette: palette)

                legendRow([
                    (palette.chartDaySleep, pick("Dan", "Day")),
                    (palette.chartNightSleep, pick("Noć", "Night")),
                    (palette.chartFeedMarker, pick("Hranjenje", "Feed"))
                ])
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.bottom, NotebookSpacing.md)
            }
            .padding(.top, NotebookSpacing.md)
            .notebookLedgerSurface(palette: palette)
        }
    }

    // MARK: - 2. Day Selector Chips

    private var daySelectorStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: NotebookSpacing.xs) {
                ForEach(Array(days.enumerated()), id: \.element.id) { index, day in
                    Button {
                        if reduceMotion {
                            selectedDayIndex = index
                        } else {
                            withAnimation(.easeInOut(duration: 0.18)) {
                                selectedDayIndex = index
                            }
                        }
                    } label: {
                        Text(chipTitle(for: day))
                            .monospacedDigit()
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette,
                            isSelected: clampedSelectedIndex == index,
                            accent: palette.accent
                        )
                    )
                    .accessibilityLabel(
                        SerbianFormatter.formatDayHeading(
                            for: day.dateKey,
                            now: now,
                            timeZone: tz,
                            locale: locale
                        )
                    )
                    .accessibilityAddTraits(clampedSelectedIndex == index ? .isSelected : [])
                }
            }
        }
    }

    // MARK: - 3. Selected-Day Factual Breakdown

    private var selectedDayBreakdownSection: some View {
        let heading: String = {
            if let day = selectedDay {
                let dayTitle = SerbianFormatter.formatDayHeading(
                    for: day.dateKey,
                    now: now,
                    timeZone: tz,
                    locale: locale
                )
                return pick("Zabeleženo za: \(dayTitle)", "Recorded for: \(dayTitle)")
            }
            return pick("Zabeleženo za izabrani dan", "Recorded for selected day")
        }()

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(heading)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            if let day = selectedDay {
                VStack(spacing: 0) {
                    breakdownRow(
                        icon: "moon.zzz",
                        title: pick("San", "Sleep"),
                        value: sleepSummaryText(for: day),
                        detail: sleepBreakdownDetail(for: day)
                    )

                    NotebookHairlineDivider(palette: palette)

                    breakdownRow(
                        icon: "drop",
                        title: pick("Hranjenje", "Feeds"),
                        value: feedSummaryText(for: day),
                        detail: feedVolumeDetail(for: day)
                    )

                    NotebookHairlineDivider(palette: palette)

                    breakdownRow(
                        icon: "leaf",
                        title: pick("Pelene", "Diapers"),
                        value: diaperSummaryText(for: day),
                        detail: diaperBreakdownDetail(for: day)
                    )

                    if day.tummyTimeCount > 0 {
                        NotebookHairlineDivider(palette: palette)

                        breakdownRow(
                            icon: "figure.play",
                            title: store.l10n.tummyTimeTitle,
                            value: "\(day.tummyTimeMinutes) min",
                            detail: nil
                        )
                    }
                }
                .notebookLedgerSurface(palette: palette)
            } else {
                Text(pick("Nema zapisa", "No records"))
                    .font(.body)
                    .foregroundStyle(palette.secondaryText)
                    .padding(NotebookSpacing.md)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .notebookLedgerSurface(palette: palette)
            }
        }
    }

    private func breakdownRow(
        icon: String,
        title: String,
        value: String,
        detail: String?
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            if dynamicTypeSize.isAccessibilitySize {
                HStack(spacing: NotebookSpacing.xs) {
                    Image(systemName: icon)
                        .foregroundStyle(palette.secondaryText)
                    Text(title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(palette.secondaryText)
                }
                Text(value)
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.primaryText)
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    HStack(spacing: NotebookSpacing.xs) {
                        Image(systemName: icon)
                            .foregroundStyle(palette.secondaryText)
                        Text(title)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(palette.secondaryText)
                    }
                    Spacer(minLength: NotebookSpacing.xs)
                    Text(value)
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.trailing)
                }
            }

            if let detail {
                Text(detail)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    // MARK: - 4. Developmental Sleep Stage Timeline

    private var developmentalStagesSection: some View {
        let activeStage = store.developmentalStage

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Razvojne faze spavanja (0–12 meseci)", "Developmental sleep stages (0–12 months)"))
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            if activeStage == nil {
                Text(pick(
                    "Dodaj uzrast u Podešavanjima da vidiš fazu.",
                    "Add baby age in Settings to highlight the matching stage."
                ))
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: 0) {
                stageRow(
                    stage: .month1,
                    title: pick("1. mesec · Nepravilni ciklusi", "Month 1 · Irregular cycles"),
                    subtitle: pick(
                        "Veza između hipotalamusa i moždanog stabla tek sazreva; spavanje je raspoređeno kroz ceo dan i noć.",
                        "Connections between the hypothalamus and brainstem are still forming; sleep spreads across day and night."
                    ),
                    isCurrent: activeStage == .month1
                )

                NotebookHairlineDivider(palette: palette)

                stageRow(
                    stage: .circadianBridge,
                    title: pick("3–4. mesec · Cirkadijalni most", "Months 3–4 · Circadian bridge"),
                    subtitle: pick(
                        "Uz dnevno svetlo i noćni mir postepeno počinje jasnije izdvajanje dužih noćnih blokova.",
                        "Alongside daytime light and nighttime calm, longer night stretches often begin to emerge."
                    ),
                    isCurrent: activeStage == .circadianBridge
                )

                NotebookHairlineDivider(palette: palette)

                stageRow(
                    stage: .steadyRhythm,
                    title: pick("8–12. mesec · Stabilniji noćni ritam", "Months 8–12 · Steadier night rhythm"),
                    subtitle: pick(
                        "Noćni blokovi sna postaju duži, a dnevne dremke dobijaju predvidljiviji raspored.",
                        "Nighttime sleep stretches tend to lengthen and daytime naps often settle into steadier patterns."
                    ),
                    isCurrent: activeStage == .steadyRhythm
                )
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    private func stageRow(
        stage: DevelopmentalStage,
        title: String,
        subtitle: String,
        isCurrent: Bool
    ) -> some View {
        HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(isCurrent ? palette.accent : palette.border)
                .frame(width: 4)
                .padding(.vertical, 2)

            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                if isCurrent {
                    Text(pick("Trenutna faza", "Current stage"))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.accent)
                }

                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)

                Text(subtitle)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(NotebookSpacing.md)
        .background(isCurrent ? palette.elevatedSurface.opacity(0.6) : Color.clear)
        .accessibilityElement(children: .combine)
    }

    // MARK: - 5. Three 7-Day Factual Charts

    private var sleepChartSection: some View {
        let dayLabel = pick("Dan", "Day")
        let nightLabel = pick("Noć", "Night")
        let maxSleep = max(
            4.0,
            chronologicalDays.map { $0.daySleepHours + $0.nightSleepHours }.max() ?? 0.0
        )
        let upperBound = ceil(maxSleep + 1.0)

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("San po danima", "Sleep by day"))
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                legendRow([
                    (palette.chartDaySleep, dayLabel),
                    (palette.chartNightSleep, nightLabel)
                ])

                Chart {
                    ForEach(chronologicalDays) { day in
                        let xLabel = chartAxisLabel(for: day)
                        if day.daySleepHours <= 0 && day.nightSleepHours <= 0 {
                            BarMark(
                                x: .value(pick("Datum", "Date"), xLabel),
                                y: .value(pick("Sati", "Hours"), 0.0)
                            )
                            .foregroundStyle(Color.clear)
                            .annotation(position: .top, alignment: .center) {
                                Text("—")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        } else {
                            if day.daySleepHours > 0 {
                                BarMark(
                                    x: .value(pick("Datum", "Date"), xLabel),
                                    y: .value(pick("Sati", "Hours"), day.daySleepHours)
                                )
                                .foregroundStyle(by: .value(pick("Deo dana", "Period"), dayLabel))
                            }
                            if day.nightSleepHours > 0 {
                                BarMark(
                                    x: .value(pick("Datum", "Date"), xLabel),
                                    y: .value(pick("Sati", "Hours"), day.nightSleepHours)
                                )
                                .foregroundStyle(by: .value(pick("Deo dana", "Period"), nightLabel))
                            }
                        }
                    }
                }
                .chartForegroundStyleScale([
                    dayLabel: palette.chartDaySleep,
                    nightLabel: palette.chartNightSleep
                ])
                .chartLegend(.hidden)
                .chartYScale(domain: 0...upperBound)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(palette.border)
                        AxisValueLabel {
                            if let num = value.as(Double.self) {
                                Text("\(Int(num)) h")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let text = value.as(String.self) {
                                Text(text)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .frame(height: 170)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(pick("San po danima", "Sleep by day"))
                .accessibilityValue(sleepChartAccessibilitySummary())
            }
            .nurseryCard(palette: palette)
        }
    }

    private var feedChartSection: some View {
        let feedLegend = pick("Hranjenje", "Feed")
        let maxFeeds = max(4, chronologicalDays.map(\.feedCount).max() ?? 0)
        let upperBound = maxFeeds + 1

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Hranjenja po danima", "Feeds by day"))
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                legendRow([
                    (palette.chartFeedMarker, feedLegend)
                ])

                if let selectedDay, selectedDay.bottleVolumeMl > 0 {
                    let volumeFormatted = SerbianFormatter.formatVolume(
                        ml: selectedDay.bottleVolumeMl,
                        unit: store.babyProfile.volumeUnit,
                        locale: locale
                    )
                    Text(
                        pick(
                            "Zabeležena količina na flašicu za izabrani dan: \(volumeFormatted)",
                            "Recorded bottle volume for selected day: \(volumeFormatted)"
                        )
                    )
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                }

                Chart {
                    ForEach(chronologicalDays) { day in
                        let xLabel = chartAxisLabel(for: day)
                        if day.feedCount == 0 {
                            BarMark(
                                x: .value(pick("Datum", "Date"), xLabel),
                                y: .value(pick("Broj", "Count"), 0)
                            )
                            .foregroundStyle(Color.clear)
                            .annotation(position: .top, alignment: .center) {
                                Text("—")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        } else {
                            BarMark(
                                x: .value(pick("Datum", "Date"), xLabel),
                                y: .value(pick("Broj", "Count"), day.feedCount)
                            )
                            .foregroundStyle(palette.chartFeedMarker)
                        }
                    }
                }
                .chartLegend(.hidden)
                .chartYScale(domain: 0...upperBound)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(palette.border)
                        AxisValueLabel {
                            if let num = value.as(Int.self) {
                                Text("\(num)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let text = value.as(String.self) {
                                Text(text)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .frame(height: 155)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(pick("Hranjenja po danima", "Feeds by day"))
                .accessibilityValue(feedChartAccessibilitySummary())
            }
            .nurseryCard(palette: palette)
        }
    }

    private var diaperChartSection: some View {
        let wetLabel = pick("Mokre", "Wet")
        let dirtyLabel = pick("Prljave", "Dirty")
        let noDetailsLabel = pick("Bez detalja", "No details")
        let hasUnspecifiedOnlyDay = chronologicalDays.contains {
            $0.totalDiapers > 0 && $0.wetDiapers == 0 && $0.dirtyDiapers == 0
        }
        let maxDiapers = max(
            4,
            chronologicalDays.map { max($0.totalDiapers, $0.wetDiapers + $0.dirtyDiapers) }.max() ?? 0
        )
        let upperBound = maxDiapers + 1

        var legendItems: [(Color, String)] = [
            (palette.chartDiaperWet, wetLabel),
            (palette.chartDiaperDirty, dirtyLabel)
        ]
        if hasUnspecifiedOnlyDay {
            legendItems.append((palette.secondaryText, noDetailsLabel))
        }

        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(pick("Pelene po danima", "Diapers by day"))
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                legendRow(legendItems)

                Chart {
                    ForEach(chronologicalDays) { day in
                        let xLabel = chartAxisLabel(for: day)
                        if day.totalDiapers == 0 {
                            BarMark(
                                x: .value(pick("Datum", "Date"), xLabel),
                                y: .value(pick("Broj", "Count"), 0)
                            )
                            .foregroundStyle(Color.clear)
                            .annotation(position: .top, alignment: .center) {
                                Text("—")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        } else if day.wetDiapers == 0 && day.dirtyDiapers == 0 {
                            BarMark(
                                x: .value(pick("Datum", "Date"), xLabel),
                                y: .value(pick("Broj", "Count"), day.totalDiapers)
                            )
                            .foregroundStyle(by: .value(pick("Stanje", "State"), noDetailsLabel))
                        } else {
                            if day.wetDiapers > 0 {
                                BarMark(
                                    x: .value(pick("Datum", "Date"), xLabel),
                                    y: .value(pick("Broj", "Count"), day.wetDiapers)
                                )
                                .foregroundStyle(by: .value(pick("Stanje", "State"), wetLabel))
                            }
                            if day.dirtyDiapers > 0 {
                                BarMark(
                                    x: .value(pick("Datum", "Date"), xLabel),
                                    y: .value(pick("Broj", "Count"), day.dirtyDiapers)
                                )
                                .foregroundStyle(by: .value(pick("Stanje", "State"), dirtyLabel))
                            }
                        }
                    }
                }
                .chartForegroundStyleScale([
                    wetLabel: palette.chartDiaperWet,
                    dirtyLabel: palette.chartDiaperDirty,
                    noDetailsLabel: palette.secondaryText
                ])
                .chartLegend(.hidden)
                .chartYScale(domain: 0...upperBound)
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                            .foregroundStyle(palette.border)
                        AxisValueLabel {
                            if let num = value.as(Int.self) {
                                Text("\(num)")
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .chartXAxis {
                    AxisMarks { value in
                        AxisValueLabel {
                            if let text = value.as(String.self) {
                                Text(text)
                                    .font(.caption.monospacedDigit())
                                    .foregroundStyle(palette.secondaryText)
                            }
                        }
                    }
                }
                .frame(height: 155)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(pick("Pelene po danima", "Diapers by day"))
                .accessibilityValue(diaperChartAccessibilitySummary())
            }
            .nurseryCard(palette: palette)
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

    // MARK: - Helpers

    @ViewBuilder
    private func legendRow(_ items: [(Color, String)]) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                ForEach(items, id: \.1) { item in
                    legendBadge(color: item.0, title: item.1)
                }
            }
        } else {
            HStack(spacing: NotebookSpacing.md) {
                ForEach(items, id: \.1) { item in
                    legendBadge(color: item.0, title: item.1)
                }
                Spacer(minLength: 0)
            }
        }
    }

    private func legendBadge(color: Color, title: String) -> some View {
        HStack(spacing: NotebookSpacing.xs) {
            Circle()
                .fill(color)
                .frame(width: 10, height: 10)
            Text(title)
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.secondaryText)
        }
    }

    private func chipTitle(for day: RhythmDaySummary) -> String {
        if day.dayIndex == 0 {
            return pick("Danas", "Today")
        }
        if day.dayIndex == 1 {
            return pick("Juče", "Yesterday")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let comps = calendar.dateComponents([.day, .month], from: day.date)
        let d = comps.day ?? 1
        let m = comps.month ?? 1
        return locale == .srLatn ? "\(d).\(m)." : "\(m)/\(d)"
    }

    private func chartAxisLabel(for day: RhythmDaySummary) -> String {
        if day.dayIndex == 0 {
            return pick("Danas", "Today")
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = tz
        let comps = calendar.dateComponents([.day, .month], from: day.date)
        let d = comps.day ?? 1
        let m = comps.month ?? 1
        return locale == .srLatn ? "\(d).\(m)." : "\(m)/\(d)"
    }

    private func sleepSummaryText(for day: RhythmDaySummary) -> String {
        guard !day.sleepArcs.isEmpty else {
            return pick("Nema zapisa", "No records")
        }
        let totalSeconds = TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60)
        return SerbianFormatter.formatDuration(seconds: totalSeconds, locale: locale)
    }

    private func sleepBreakdownDetail(for day: RhythmDaySummary) -> String? {
        guard !day.sleepArcs.isEmpty else { return nil }
        let dayText = SerbianFormatter.formatDuration(seconds: TimeInterval(day.daySleepMinutes * 60), locale: locale)
        let nightText = SerbianFormatter.formatDuration(seconds: TimeInterval(day.nightSleepMinutes * 60), locale: locale)
        return pick("Dan: \(dayText) · Noć: \(nightText)", "Day: \(dayText) · Night: \(nightText)")
    }

    private func feedSummaryText(for day: RhythmDaySummary) -> String {
        guard day.feedCount > 0 else {
            return pick("Nema zapisa", "No records")
        }
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: day.feedCount,
                one: "hranjenje",
                few: "hranjenja",
                many: "hranjenja"
            )
        case .en:
            return day.feedCount == 1 ? "1 feed" : "\(day.feedCount) feeds"
        }
    }

    private func feedVolumeDetail(for day: RhythmDaySummary) -> String? {
        guard day.bottleVolumeMl > 0 else { return nil }
        let formatted = SerbianFormatter.formatVolume(
            ml: day.bottleVolumeMl,
            unit: store.babyProfile.volumeUnit,
            locale: locale
        )
        return pick("Flašica: \(formatted)", "Bottle: \(formatted)")
    }

    private func diaperSummaryText(for day: RhythmDaySummary) -> String {
        guard day.totalDiapers > 0 else {
            return pick("Nema zapisa", "No records")
        }
        switch locale {
        case .srLatn:
            return SerbianFormatter.formatPlural(
                count: day.totalDiapers,
                one: "pelena",
                few: "pelene",
                many: "pelena"
            )
        case .en:
            return day.totalDiapers == 1 ? "1 diaper" : "\(day.totalDiapers) diapers"
        }
    }

    private func diaperBreakdownDetail(for day: RhythmDaySummary) -> String? {
        guard day.totalDiapers > 0 else { return nil }
        if day.wetDiapers == 0 && day.dirtyDiapers == 0 {
            return pick("Zabeleženo bez detalja", "Logged without details")
        }
        return pick(
            "Mokre: \(day.wetDiapers) · Prljave: \(day.dirtyDiapers)",
            "Wet: \(day.wetDiapers) · Dirty: \(day.dirtyDiapers)"
        )
    }

    private func sleepChartAccessibilitySummary() -> String {
        chronologicalDays.map { day in
            let title = chipTitle(for: day)
            if day.sleepArcs.isEmpty {
                return "\(title): \(pick("nema zapisa", "no records"))"
            }
            return "\(title): \(sleepSummaryText(for: day))"
        }.joined(separator: "; ")
    }

    private func feedChartAccessibilitySummary() -> String {
        chronologicalDays.map { day in
            let title = chipTitle(for: day)
            return "\(title): \(feedSummaryText(for: day))"
        }.joined(separator: "; ")
    }

    private func diaperChartAccessibilitySummary() -> String {
        chronologicalDays.map { day in
            let title = chipTitle(for: day)
            return "\(title): \(diaperSummaryText(for: day))"
        }.joined(separator: "; ")
    }
}
