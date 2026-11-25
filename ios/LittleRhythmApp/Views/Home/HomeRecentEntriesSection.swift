import LittleRhythmCore
import SwiftUI

struct HomeRecentEntriesSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.homeLedgerTitle)
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                HomeLedgerRow(
                    categoryTitle: l10n.actionFeed,
                    icon: "drop",
                    emptyText: l10n.homeEmptyFeed,
                    event: store.home.lastFeed,
                    now: now,
                    timeZone: timeZone,
                    locale: locale,
                    volumeUnit: store.babyProfile.volumeUnit,
                    palette: palette,
                    extraFooter: store.home.lastBreastSideMemory.map { mem in
                        "\(l10n.feedLastSideMemory) \(l10n.sideName(mem.side))"
                    }
                )

                NotebookHairlineDivider(palette: palette)

                HomeLedgerRow(
                    categoryTitle: l10n.actionDiaper,
                    icon: "leaf",
                    emptyText: l10n.homeEmptyDiaper,
                    event: store.home.lastDiaper,
                    now: now,
                    timeZone: timeZone,
                    locale: locale,
                    volumeUnit: store.babyProfile.volumeUnit,
                    palette: palette,
                    extraFooter: nil
                )

                NotebookHairlineDivider(palette: palette)

                HomeLedgerRow(
                    categoryTitle: l10n.actionSleep,
                    icon: "moon.zzz",
                    emptyText: l10n.homeEmptySleep,
                    event: store.home.lastCompletedSleep,
                    now: now,
                    timeZone: timeZone,
                    locale: locale,
                    volumeUnit: store.babyProfile.volumeUnit,
                    palette: palette,
                    extraFooter: nil
                )
            }
            .notebookLedgerSurface(palette: palette)
        }
    }
}

private struct HomeLedgerRow: View {
    let categoryTitle: String
    let icon: String
    let emptyText: String
    let event: BabyEvent?
    let now: Date
    let timeZone: TimeZone
    let locale: AppLocale
    let volumeUnit: VolumeUnit
    let palette: NurseryPalette
    let extraFooter: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            HStack(spacing: NotebookSpacing.xs) {
                Image(systemName: icon)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .accessibilityHidden(true)
                Text(categoryTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.secondaryText)
            }

            if let event {
                eventContent(event)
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

    @ViewBuilder
    private func eventContent(_ event: BabyEvent) -> some View {
        let recordedTimestamp = SerbianFormatter.formatObservationTime(
            event,
            now: now,
            displayTimeZone: timeZone,
            locale: locale
        )
        let freshness = NotebookFormatting.recentRelativeFreshness(
            for: event,
            now: now,
            locale: locale
        )

        timestampRow(recordedTimestamp: recordedTimestamp, freshness: freshness)

        Text(
            SerbianFormatter.formatEventSummary(
                event,
                locale: locale,
                volumeUnit: volumeUnit
            )
        )
        .font(.subheadline)
        .foregroundStyle(palette.secondaryText)
        .fixedSize(horizontal: false, vertical: true)

        if let extraFooter {
            Text(extraFooter)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .padding(.top, NotebookSpacing.xxs)
        }
    }

    @ViewBuilder
    private func timestampRow(recordedTimestamp: String, freshness: String?) -> some View {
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
    }
}
