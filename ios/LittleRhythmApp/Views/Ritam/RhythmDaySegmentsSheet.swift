import LittleRhythmCore
import SwiftUI

/// Accessible sheet opened by tapping the 24h clock center summary,
/// listing the selected day's precomputed sleep arcs and feed points chronologically.
struct RhythmDaySegmentsSheet: View {
    let day: RhythmDaySummary
    let l10n: L10n
    let palette: NurseryPalette
    let locale: AppLocale
    let now: Date
    let timeZone: TimeZone
    var onGoHome: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var dayHeading: String {
        SerbianFormatter.formatDayHeading(for: day.dateKey, now: now, timeZone: timeZone, locale: locale)
    }

    private var sleepTotalText: String {
        guard !day.sleepArcs.isEmpty else { return "—" }
        let totalSeconds = TimeInterval((day.daySleepMinutes + day.nightSleepMinutes) * 60)
        return SerbianFormatter.formatDuration(seconds: totalSeconds, locale: locale)
    }

    private var feedTotalText: String {
        day.feedCount > 0 ? RhythmDayFormatters.feedSummaryText(for: day, locale: locale) : "—"
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.lg) {
                    VStack(spacing: 0) {
                        ledgerRow(dot: palette.chartDaySleep, label: l10n.actionSleep, primary: sleepTotalText)
                        NotebookHairlineDivider(palette: palette)
                        ledgerRow(dot: palette.chartFeedMarker, label: l10n.actionFeed, primary: feedTotalText)
                    }
                    .notebookLedgerSurface(palette: palette)

                    if day.sleepArcs.isEmpty && day.feedPoints.isEmpty {
                        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                            Text(l10n.rhythmSegmentsEmpty)
                                .font(.body).foregroundStyle(palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                            if let onGoHome {
                                Button {
                                    dismiss()
                                    onGoHome()
                                } label: {
                                    Text(l10n.goToHomeAction)
                                        .frame(maxWidth: .infinity, alignment: .center)
                                }
                                .buttonStyle(
                                    NotebookSecondaryActionRowStyle(
                                        palette: palette,
                                        minHeight: NotebookSpacing.minHitTarget,
                                        foregroundColor: palette.accent
                                    )
                                )
                                .accessibilityIdentifier("ritam.segments.goHome")
                            }
                        }
                        .padding(NotebookSpacing.md).frame(maxWidth: .infinity, alignment: .leading)
                        .notebookLedgerSurface(palette: palette)
                    } else {
                        if !day.sleepArcs.isEmpty {
                            segmentSection(title: l10n.actionSleep) {
                                ForEach(Array(day.sleepArcs.enumerated()), id: \.offset) { index, arc in
                                    if index > 0 { NotebookHairlineDivider(palette: palette) }
                                    sleepRow(arc)
                                }
                            }
                        }
                        if !day.feedPoints.isEmpty {
                            segmentSection(title: l10n.actionFeed) {
                                ForEach(Array(day.feedPoints.enumerated()), id: \.offset) { index, feed in
                                    if index > 0 { NotebookHairlineDivider(palette: palette) }
                                    ledgerRow(
                                        dot: palette.chartFeedMarker,
                                        label: feedMethodLabel(feed.method),
                                        primary: SerbianFormatter.formatClock24(feed.occurredAtUtc, in: timeZone)
                                    )
                                }
                            }
                        }
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset).padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .accessibilityIdentifier("ritam.segments.sheet")
            .navigationTitle(dayHeading)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(l10n.closeAction) { dismiss() } }
            }
        }
    }

    private func segmentSection<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(title).titleRounded(.headline, weight: .semibold)
                .foregroundStyle(palette.primaryText).accessibilityAddTraits(.isHeader)
            VStack(spacing: 0) { content() }.notebookLedgerSurface(palette: palette)
        }
    }

    private func sleepRow(_ arc: RhythmSleepArc) -> some View {
        let range =
            "\(RhythmDayFormatters.formatMinuteClock(arc.startMinuteOfDay))–"
            + "\(RhythmDayFormatters.formatMinuteClock(arc.endMinuteOfDay))"
        let mins = max(1, Int((arc.endMinuteOfDay - arc.startMinuteOfDay).rounded()))
        let duration = SerbianFormatter.formatDuration(seconds: TimeInterval(mins * 60), locale: locale)
        let detail = arc.isActive ? "\(duration) · \(l10n.homeDanasSleepActive)" : duration
        return ledgerRow(
            dot: arc.isNight ? palette.chartNightSleep : palette.chartDaySleep,
            label: arc.isNight ? l10n.rhythmSegmentsNightTag : l10n.rhythmSegmentsDayTag,
            primary: range,
            secondary: detail
        )
    }

    private func ledgerRow(dot: Color, label: String, primary: String, secondary: String? = nil) -> some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    tagLabel(dot: dot, text: label)
                    Text(primary).number(.body, weight: .semibold).foregroundStyle(palette.primaryText)
                    if let secondary {
                        Text(secondary).number(.footnote, weight: .medium).foregroundStyle(palette.secondaryText)
                    }
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    tagLabel(dot: dot, text: label)
                    if secondary != nil {
                        Text(primary).number(.body, weight: .semibold).foregroundStyle(palette.primaryText)
                            .fixedSize(horizontal: true, vertical: false)
                    }
                    Spacer(minLength: NotebookSpacing.xs)
                    if let secondary {
                        Text(secondary).number(.footnote, weight: .medium)
                            .foregroundStyle(palette.secondaryText).multilineTextAlignment(.trailing)
                    } else {
                        Text(primary).number(.body, weight: .semibold).foregroundStyle(palette.primaryText)
                    }
                }
            }
        }
        .padding(NotebookSpacing.md).frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func tagLabel(dot: Color, text: String) -> some View {
        HStack(spacing: NotebookSpacing.xs) {
            Circle().fill(dot).frame(width: 10, height: 10).accessibilityHidden(true)
            Text(text).font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText).fixedSize(horizontal: false, vertical: true)
        }
    }

    private func feedMethodLabel(_ method: FeedMethod?) -> String {
        switch method {
        case .breast: return "\(l10n.actionFeed) · \(l10n.feedMethodBreast)"
        case .bottle: return "\(l10n.actionFeed) · \(l10n.feedMethodBottle)"
        case nil: return l10n.actionFeed
        }
    }
}
