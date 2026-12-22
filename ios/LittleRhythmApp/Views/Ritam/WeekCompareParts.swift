import LittleRhythmCore
import SwiftUI

/// One weekly fact: this week beside the week before, each with the count of logged nights or evenings under it.
/// When the report holds the comparison back, the reason stands in place of the numbers and the counts stay.
struct WeekFactBlock: View {
    struct Side {
        let title: String
        let value: String
        let count: String
    }

    let id: String
    let title: String
    let leftOut: String?
    let current: Side
    let previous: Side
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let columns =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: NotebookSpacing.sm))
            : AnyLayout(HStackLayout(alignment: .top, spacing: NotebookSpacing.md))
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(title)
                .titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            if let leftOut {
                Text(leftOut)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("ritam.week.\(id).leftOut")
            }
            columns {
                column(current, "current")
                column(previous, "previous")
            }
        }
    }

    private func column(_ side: Side, _ week: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(side.title)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
            if leftOut == nil {
                Text(side.value)
                    .heroNumber(.title2, weight: .bold)
                    .foregroundStyle(palette.primaryText)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Text(side.count)
                .font(.number(.footnote, weight: .regular))
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("ritam.week.\(id).\(week)")
    }
}

/// The seven nights of one week as small rings in a row, Monday first. VoiceOver reads each night's longest sleep
/// and evening feeds.
struct WeekRingRow: View {
    let title: String
    let week: WeeklyChangeWeekRange
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone

    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let evenings = Dictionary(week.evenings.map { ($0.dateKey, $0) }) { first, _ in first }
        let perRow = dynamicTypeSize.isAccessibilitySize ? 3 : 7
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(title)
                .titleRounded(.subheadline, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)
            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: perRow),
                spacing: NotebookSpacing.xs
            ) {
                ForEach(week.nights) { night in
                    let evening = evenings[night.dateKey]
                    VStack(spacing: 2) {
                        WeekCompareMiniRing(
                            stretches: night.allSleeps,
                            longestStretchId: night.longestStretch?.id,
                            eveningFeedMinutes: evening?.feedMinutesOfDay ?? [],
                            hasFeedCluster: evening?.hasCluster == true,
                            theme: palette.resolvedTheme,
                            increasedContrast: contrast == .increased
                        )
                        .equatable()
                        Text(l10n.weeklyChangeShortWeekday(date: night.date, timeZone: timeZone))
                            .calmCaption(.caption, design: .rounded, weight: .medium)
                            .foregroundStyle(palette.secondaryText)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(
                        l10n.weeklyChangeNightA11y(night: night, evening: evening, now: now, timeZone: timeZone))
                }
            }
        }
    }
}

/// A strip of the painted shore with the hedgehog on its grass, above the weekly numbers. One still picture: no
/// timer, no motion, and nothing about the baby.
struct WeekShoreStrip: View {
    let palette: NurseryPalette

    @Environment(\.colorSchemeContrast) private var contrast

    private var night: Bool { palette.resolvedTheme == .night }

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let ground = proxy.size.height * 0.86
            let hedgehog: CGFloat = 72
            ZStack(alignment: .topLeading) {
                ShorePainting(night: night, showsMoon: false)
                    .frame(width: width, height: width)
                    .offset(y: ground - width * ShorePainting.grassLine)
                    .frame(width: width, height: proxy.size.height, alignment: .topLeading)
                    .opacity(contrast == .increased ? 0.4 : (night ? 0.74 : 0.95))
                Image(decorative: MascotArt.rig(night ? "sleep" : "idle", night: night)).resizable().scaledToFit()
                    .frame(width: hedgehog, height: hedgehog)
                    .colorMultiply(Color(white: night ? 0.78 : 1))
                    .position(x: width * 0.72, y: ground - hedgehog * (MascotArt.floorY - 0.5))
            }
        }
        .frame(height: 104)
        .clipShape(RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous))
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
