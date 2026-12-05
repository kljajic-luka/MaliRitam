import LittleRhythmCore
import SwiftUI

enum RitamSection: Hashable {
    case day
    case thisWeek
}

/// AX5-adaptive switcher between the 24-hour `Dan` ring and `Ova nedelja` weekly comparison (`FD #27` spec §4).
struct RitamSectionSwitcher: View {
    @Binding var selection: RitamSection
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    sectionButton(.day, title: l10n.ritamSectionDay, identifier: "ritam.section.day")
                    sectionButton(.thisWeek, title: l10n.ritamSectionThisWeek, identifier: "ritam.section.thisWeek")
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    sectionButton(.day, title: l10n.ritamSectionDay, identifier: "ritam.section.day")
                    sectionButton(.thisWeek, title: l10n.ritamSectionThisWeek, identifier: "ritam.section.thisWeek")
                }
            }
        }
        .haptic(.selection, trigger: selection)
        .motion(.select, value: selection)
    }

    private func sectionButton(_ section: RitamSection, title: String, identifier: String) -> some View {
        let isSelected = selection == section
        return Button {
            selection = section
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: isSelected, accent: palette.accent))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}

/// Always-available `Ritam -> Ova nedelja` comparison showing both weeks' nights/evenings, counts,
/// and neutral suppression reason behind `"Zašto?"` (`FD #27` D6, D20–D24, spec §4).
struct WeekCompareView: View {
    let report: WeeklyChangeReport
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.motionClock) private var clock

    @State private var showWhyDetails = false
    @State private var whyHapticCount = 0

    private var isSuppressed: Bool {
        report.sleepSummary.suppressionReason != nil || report.eveningSummary.suppressionReason != nil
    }

    private var gridColumns: [GridItem] {
        let columnCount: Int
        if dynamicTypeSize.isAccessibilitySize {
            columnCount = 2
        } else if dynamicTypeSize >= .xLarge {
            columnCount = 3
        } else {
            columnCount = 4
        }
        return Array(repeating: GridItem(.flexible(), spacing: NotebookSpacing.xs), count: columnCount)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
            summaryCard
            weekSection(title: l10n.weeklyChangeTitle, week: report.currentWeek)
            weekSection(title: l10n.weeklyChangePreviousWeekTitle, week: report.previousWeek)
            Text(l10n.weeklyChangeFooter)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityIdentifier("ritam.weekCompare")
    }

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            if !report.observations.isEmpty {
                ForEach(Array(report.observations.enumerated()), id: \.offset) { _, observation in
                    Text(l10n.weeklyChangeObservationText(observation))
                        .font(.body)
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(3)
                        .fixedSize(horizontal: false, vertical: true)
                }
                whyCountsList
            } else if isSuppressed {
                Text(l10n.weeklyChangeNotEnoughTitle)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                whyDisclosureButton
                if showWhyDetails {
                    whyCountsList
                }
            } else {
                Text(l10n.weeklyChangeSteadySummary)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
                whyCountsList
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
        .haptic(.selection, trigger: whyHapticCount)
    }

    private var whyDisclosureButton: some View {
        Button {
            whyHapticCount += 1
            let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
            withAnimation(resolved.animation) {
                showWhyDetails.toggle()
            }
        } label: {
            HStack(spacing: NotebookSpacing.xxs) {
                Text(l10n.weeklyChangeWhyAction)
                Image(systemName: showWhyDetails ? "chevron.up" : "chevron.down")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: showWhyDetails, accent: palette.accent))
        .accessibilityAddTraits(showWhyDetails ? .isSelected : [])
        .accessibilityIdentifier("ritam.weekCompare.why")
    }

    private var whyCountsList: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            ForEach(Array(l10n.weeklyChangeWhyLines(report: report).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func weekSection(title: String, week: WeeklyChangeWeekRange) -> some View {
        let eveningsByKey = Dictionary(uniqueKeysWithValues: week.evenings.map { ($0.dateKey, $0) })
        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(title)
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            LazyVGrid(columns: gridColumns, spacing: NotebookSpacing.xs) {
                ForEach(week.nights) { night in
                    WeekCompareDayCell(
                        night: night,
                        evening: eveningsByKey[night.dateKey],
                        l10n: l10n,
                        palette: palette,
                        now: now,
                        timeZone: timeZone
                    )
                }
            }
            .nurseryCard(palette: palette)
        }
    }
}
