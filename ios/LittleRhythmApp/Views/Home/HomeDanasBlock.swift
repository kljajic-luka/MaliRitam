import LittleRhythmCore
import SwiftUI

struct HomeFirstLogSettleModifier: ViewModifier {
    @Bindable var store: AppStore
    let isCaptureSheetOpen: Bool
    @Binding var isPlaying: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var wasSheetOpenForPending = false
    @State private var settleTask: Task<Void, Never>?

    func body(content: Content) -> some View {
        content
            .onAppear { evaluate() }
            .onChange(of: store.pendingFirstLogSettle) { _, _ in evaluate() }
            .onChange(of: isCaptureSheetOpen) { _, _ in evaluate() }
            .onChange(of: store.homeDanasSummary.isEmpty) { _, isEmpty in if isEmpty { cancelSettle() } }
            .onDisappear { cancelSettle() }
    }

    private func evaluate() {
        if store.homeDanasSummary.isEmpty {
            cancelSettle()
            return
        }
        guard store.pendingFirstLogSettle, !isPlaying, settleTask == nil else { return }
        if isCaptureSheetOpen {
            wasSheetOpenForPending = true
            return
        }
        let waitForDismiss = wasSheetOpenForPending
        wasSheetOpenForPending = false
        let anim = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: store.clock).animation
        settleTask = Task { @MainActor in
            if waitForDismiss { try? await Task.sleep(for: .milliseconds(120)) }
            guard !Task.isCancelled, store.pendingFirstLogSettle, !store.homeDanasSummary.isEmpty else {
                settleTask = nil
                return
            }
            withAnimation(anim) { isPlaying = true }
            try? await Task.sleep(for: .milliseconds(1_100))
            guard !Task.isCancelled else {
                isPlaying = false
                settleTask = nil
                return
            }
            withAnimation(.easeOut(duration: 0.25)) { isPlaying = false }
            try? await Task.sleep(for: .milliseconds(250))
            if !Task.isCancelled { await store.markFirstLogSettleCompleted() }
            settleTask = nil
        }
    }

    private func cancelSettle() {
        settleTask?.cancel()
        settleTask = nil
        wasSheetOpenForPending = false
        isPlaying = false
    }
}

/// Today's totals as one quiet line between two hairlines (`FD #32` Q2, amends the `ADR-034` soft tiles):
/// feeds, sleep and wet diapers, the same numbers and spoken labels as before. Rows from AX1.
struct HomeDanasBlock: View {
    let summary: HomeDanasSummary
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        VStack(spacing: 0) {
            NotebookHairlineDivider(palette: palette)
            Group {
                if stacked {
                    VStack(spacing: NotebookSpacing.xs) { totals(stacked: true) }
                } else {
                    HStack(spacing: 0) { totals(stacked: false) }.fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, NotebookSpacing.sm)
            NotebookHairlineDivider(palette: palette)
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(l10n.homeDanasTitle)
        .accessibilityIdentifier("home.danas")
    }

    @ViewBuilder
    private func totals(stacked: Bool) -> some View {
        let feedCount = summary.today.feedCount
        total(
            value: feedCount.map(String.init) ?? "—",
            label: feedCount.map { l10n.homeDanasFeedTileLabel(count: $0) } ?? l10n.homeDanasFeedsTileEmptyLabel,
            spoken: feedCount.map { "\(l10n.homeDanasFeedCount($0)) \(l10n.homeDanasTodaySuffix)" }
                ?? "\(l10n.actionFeed): —",
            stacked: stacked)
        if !stacked { separator }

        let sleepSeconds = summary.today.totalSleepSeconds
        total(
            value: sleepSeconds.map { l10n.homeDanasCompactDuration(seconds: $0) } ?? "—",
            label: l10n.homeDanasSleepTileLabel,
            spoken: sleepSeconds.map {
                "\(l10n.actionSleep): \(l10n.homeDanasCompactDuration(seconds: $0)) \(l10n.homeDanasTodaySuffix)"
            } ?? "\(l10n.actionSleep): —",
            stacked: stacked)
        if !stacked { separator }

        let wetCount = summary.today.wetDiaperCount
        total(
            value: wetCount.map(String.init) ?? "—",
            label: wetCount.map { l10n.homeDanasWetDiaperTileLabel(count: $0) }
                ?? l10n.homeDanasWetDiapersTileEmptyLabel,
            spoken: wetCount.map {
                "\($0) \(l10n.homeDanasWetDiaperTileLabel(count: $0).lowercased()) \(l10n.homeDanasTodaySuffix)"
            } ?? "\(l10n.homeDanasWetDiapersTileEmptyLabel): —",
            stacked: stacked)
    }

    private var separator: some View {
        Rectangle().fill(palette.hairline).frame(width: 1).padding(.vertical, NotebookSpacing.xxs)
            .accessibilityHidden(true)
    }

    private func total(value: String, label: String, spoken: String, stacked: Bool) -> some View {
        let labelText = Text(label).font(.footnote.weight(.medium)).foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true).contentTransition(.opacity)
        let valueText = Text(value).number(.headline, weight: .semibold).foregroundStyle(palette.primaryText)
            .lineLimit(1).minimumScaleFactor(0.75)
            .contentTransition(allowsNumericTransition ? .numericText() : .opacity)
        return Group {
            if stacked {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.sm) {
                    labelText
                    Spacer(minLength: NotebookSpacing.sm)
                    valueText
                }
            } else {
                VStack(spacing: NotebookSpacing.xxs) {
                    labelText.multilineTextAlignment(.center)
                    valueText
                }
                .padding(.horizontal, NotebookSpacing.xxs).frame(maxWidth: .infinity)
            }
        }
        .motion(.number, value: DanasTotalReadoutState(value: value, label: label))
        .accessibilityElement(children: .ignore).accessibilityLabel(spoken)
    }
}

private struct DanasTotalReadoutState: Equatable {
    let value: String
    let label: String
}
