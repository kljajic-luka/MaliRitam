import LittleRhythmCore
import SwiftUI

/// Chronological factual summary ("Za pregled") with 24h / 3-day range toggle and CSV export.
/// Strictly excludes private `Dnevna nega` care logs.
public struct CheckupSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var selectedRange: CheckupRange = .last24Hours
    @State private var preparedExportURL: URL?
    @State private var preparedExportRowCount: Int = 0
    @State private var preparedCSVPreviewText: String?

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var currentSnapshot: CheckupSnapshot {
        switch selectedRange {
        case .last24Hours:
            return store.checkup24h
        case .lastThreeLocalDates:
            return store.checkup3d
        }
    }

    public var body: some View {
        let timeZone = store.currentTimeZone
        let now = store.currentNow
        let unit = store.babyProfile.volumeUnit
        let snapshot = currentSnapshot

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    rangeSelector
                    disclaimerBanner(timeZone: timeZone)
                    snapshotSection(snapshot: snapshot, now: now, timeZone: timeZone, unit: unit)
                    csvExportSection
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenCheckupTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                DatabaseLocator.purgeTemporaryExportFiles()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    @ViewBuilder
    private var rangeSelector: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(spacing: NotebookSpacing.xs) {
                rangeButton(.last24Hours, title: l10n.checkupRange24h)
                rangeButton(.lastThreeLocalDates, title: l10n.checkupRange3d)
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                rangeButton(.last24Hours, title: l10n.checkupRange24h)
                rangeButton(.lastThreeLocalDates, title: l10n.checkupRange3d)
            }
        }
    }

    private func disclaimerBanner(timeZone: TimeZone) -> some View {
        Text("\(l10n.checkupDisclaimer) \(l10n.checkupDisplayTimeZoneNote(timeZone.identifier))")
            .font(.footnote)
            .foregroundStyle(palette.secondaryText)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                    .fill(palette.elevatedSurface)
            )
    }

    @ViewBuilder
    private func snapshotSection(
        snapshot: CheckupSnapshot,
        now: Date,
        timeZone: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        if snapshot.isEmpty {
            EmptyStateView(
                state: .resting,
                title: l10n.screenCheckupTitle,
                message: l10n.checkupEmpty,
                palette: palette,
                compact: true
            )
        } else {
            ForEach(snapshot.groups, id: \.localDateKey) { group in
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    let heading = SerbianFormatter.formatDayHeading(
                        for: group.localDateKey, now: now, timeZone: timeZone, locale: locale
                    )
                    Text("\(heading) · \(group.localDateKey)")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.accent)

                    VStack(spacing: 0) {
                        ForEach(Array(group.events.enumerated()), id: \.element.id) { index, event in
                            if index > 0 {
                                NotebookHairlineDivider(palette: palette)
                            }
                            checkupRow(event: event, timeZone: timeZone, unit: unit)
                        }
                    }
                    .notebookLedgerSurface(palette: palette)
                }
            }
        }
    }

    private var csvExportSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Button {
                Task {
                    if let prepared = await store.prepareCSVExportFile(range: selectedRange) {
                        preparedExportURL = prepared.fileURL
                        preparedExportRowCount = prepared.result.rowCount
                        preparedCSVPreviewText = prepared.result.content
                            .split(separator: "\n", omittingEmptySubsequences: false)
                            .prefix(6)
                            .joined(separator: "\n")
                    }
                }
            } label: {
                Text(l10n.checkupExportCsvAction)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.accent
                )
            )

            if let exportURL = preparedExportURL {
                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                    Text("\(l10n.settingsExportReadyTitle) (\(preparedExportRowCount))")
                        .font(.footnote.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(palette.primaryText)

                    if let previewText = preparedCSVPreviewText, !previewText.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            Text(previewText)
                                .font(.caption.monospaced())
                                .foregroundStyle(palette.secondaryText)
                                .textSelection(.enabled)
                        }
                        .padding(NotebookSpacing.sm)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .fill(palette.elevatedSurface)
                        )
                    }

                    ShareLink(item: exportURL) {
                        Label(l10n.settingsShareCsvButton, systemImage: "square.and.arrow.up")
                            .titleRounded(.headline)
                            .foregroundStyle(palette.onAccentText)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                            .padding(.horizontal, NotebookSpacing.md)
                            .padding(.vertical, NotebookSpacing.sm)
                            .background(
                                RoundedRectangle(
                                    cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous
                                )
                                .fill(palette.accent)
                            )
                    }
                    .buttonStyle(PressableButtonStyle())
                }
                .nurseryCard(palette: palette)
            }
        }
    }

    private func rangeButton(_ range: CheckupRange, title: String) -> some View {
        Button {
            selectedRange = range
            preparedExportURL = nil
            preparedCSVPreviewText = nil
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: selectedRange == range,
                accent: palette.accent
            )
        )
    }

    @ViewBuilder
    private func checkupRow(
        event: BabyEvent,
        timeZone: TimeZone,
        unit: VolumeUnit
    ) -> some View {
        let startClock = SerbianFormatter.formatClock24(event.occurredAtUtc, in: timeZone)
        let currentOffset = timeZone.secondsFromGMT(for: event.occurredAtUtc)
        let offsetSuffix =
            event.enteredUtcOffsetSeconds != currentOffset
            ? " (\(SerbianFormatter.formatUtcOffset(event.enteredUtcOffsetSeconds)))"
            : ""
        let timeLabel: String = {
            if case .sleep(let details) = event.payload {
                let endClock = SerbianFormatter.formatClock24(details.endedAtUtc, in: timeZone)
                return "\(startClock)–\(endClock)\(offsetSuffix)"
            }
            return "\(startClock)\(offsetSuffix)"
        }()
        let summary = SerbianFormatter.formatEventSummary(event, locale: locale, volumeUnit: unit)

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(timeLabel)
                    .number(.headline)
                    .foregroundStyle(palette.primaryText)
                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(NotebookSpacing.md)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                Text(timeLabel)
                    .number(.headline)
                    .foregroundStyle(palette.primaryText)
                    .frame(minWidth: 56, alignment: .leading)

                Text(summary)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)

                Spacer(minLength: NotebookSpacing.xxs)
            }
            .padding(NotebookSpacing.md)
        }
    }
}
