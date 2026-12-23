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

/// `Ritam -> Ova nedelja` (`FD #32` Q14, `FL-R2`): two weekly facts as numbers, each beside its count of logged
/// nights or evenings. Every number and every hidden comparison comes from `WeeklyChangeReport` (`FD #27` D20–D24);
/// nothing is calculated here. A measure the report holds back is left out alone, with its reason.
struct WeekCompareView: View {
    let report: WeeklyChangeReport
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityInvertColors) private var invertsColors
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.motionClock) private var clock

    @State private var showWhyDetails = false
    @State private var whyHapticCount = 0

    private var isLargest: Bool { dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        let sleep = report.sleepSummary
        let evening = report.eveningSummary
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            // Plain paper at the largest text sizes and with inverted colours, as on Home.
            if !isLargest, !invertsColors { WeekShoreStrip(palette: palette) }
            rangeRow
            if showWhyDetails { whyLines }
            NotebookHairlineDivider(palette: palette)
            WeekFactBlock(
                id: "sleep", title: l10n.weekLongestTitle, leftOut: l10n.weeklyChangeLeftOut(sleep: sleep),
                current: side(
                    l10n.weeklyChangeTitle, sleep.currentLongestMinutes.map(l10n.weeklyChangeDuration),
                    l10n.weekNightsLogged(sleep.currentQualifyingNights, of: report.currentWeek.nightsSoFar)),
                previous: side(
                    l10n.weeklyChangePreviousWeekTitle, sleep.previousLongestMinutes.map(l10n.weeklyChangeDuration),
                    l10n.weekNightsLogged(sleep.previousQualifyingNights, of: report.previousWeek.nightsSoFar)),
                palette: palette)
            NotebookHairlineDivider(palette: palette)
            WeekFactBlock(
                id: "evenings", title: l10n.weekEveningsTitle,
                leftOut: l10n.weeklyChangeLeftOut(evening: evening),
                current: side(
                    l10n.weeklyChangeTitle,
                    l10n.weekCount(evening.currentClusterEvenings, of: evening.currentQualifyingEvenings),
                    l10n.weekEveningsLogged(evening.currentQualifyingEvenings, of: report.currentWeek.eveningsSoFar)),
                previous: side(
                    l10n.weeklyChangePreviousWeekTitle,
                    l10n.weekCount(evening.previousClusterEvenings, of: evening.previousQualifyingEvenings),
                    l10n.weekEveningsLogged(evening.previousQualifyingEvenings, of: report.previousWeek.eveningsSoFar)),
                palette: palette)
            NotebookHairlineDivider(palette: palette)
            ringRow(l10n.weeklyChangeTitle, report.currentWeek)
            ringRow(l10n.weeklyChangePreviousWeekTitle, report.previousWeek)
            Text(l10n.weeklyChangeFooter)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .haptic(.selection, trigger: whyHapticCount)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("ritam.weekCompare")
    }

    private func side(_ title: String, _ value: String?, _ count: String) -> WeekFactBlock.Side {
        WeekFactBlock.Side(title: title, value: value ?? l10n.weeklyChangeNoNightsDash, count: count)
    }

    private func ringRow(_ title: String, _ week: WeeklyChangeWeekRange) -> some View {
        WeekRingRow(title: title, week: week, l10n: l10n, palette: palette, now: now, timeZone: timeZone)
    }

    private var rangeRow: some View {
        let current = l10n.weekRange(report.currentWeek, timeZone: timeZone)
        let previous = l10n.weekRange(report.previousWeek, timeZone: timeZone)
        let layout =
            isLargest
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs))
        return layout {
            Text("\(current) / \(previous)")
                .font(.number(.subheadline, weight: .medium))
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityLabel(l10n.weekRangesSpoken(current: current, previous: previous))
                .accessibilityIdentifier("ritam.weekCompare.range")
            whyButton
        }
    }

    private var whyButton: some View {
        Button {
            whyHapticCount += 1
            let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
            withAnimation(palette.resolvedTheme == .night ? nil : resolved.animation) { showWhyDetails.toggle() }
        } label: {
            Text(l10n.weeklyChangeWhyAction)
                .font(.subheadline.weight(.medium))
                .underline()
                .foregroundStyle(palette.accent)
                .frame(
                    minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget,
                    alignment: isLargest ? .leading : .trailing
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityAddTraits(showWhyDetails ? .isSelected : [])
        .accessibilityIdentifier("ritam.weekCompare.why")
    }

    private var whyLines: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            ForEach(Array(l10n.weeklyChangeWhyLines(report: report).enumerated()), id: \.offset) { _, line in
                Text(line)
                    .font(.footnote)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ritam.weekCompare.whyLines")
    }
}
