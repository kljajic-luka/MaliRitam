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

/// Build #1 "Danas" 3 soft tiles (`ADR-034`, Spec §6.1): Sleep, Feeds, Wet Diapers (radius 24, 0.5 pt edge).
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
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.homeDanasTitle)
                .titleRounded(.title3, weight: .semibold).foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)
            if stacked {
                VStack(spacing: NotebookSpacing.xs) { tiles(stacked: true) }
            } else {
                HStack(spacing: NotebookSpacing.xs) { tiles(stacked: false) }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(l10n.homeDanasTitle)
        .accessibilityIdentifier("home.danas")
    }

    @ViewBuilder
    private func tiles(stacked: Bool) -> some View {
        let sleepVal = summary.today.totalSleepSeconds.map { l10n.homeDanasCompactDuration(seconds: $0) } ?? "—"
        let sleepSpoken =
            summary.today.totalSleepSeconds.map {
                "\(l10n.actionSleep): \(l10n.homeDanasCompactDuration(seconds: $0)) \(l10n.homeDanasTodaySuffix)"
            } ?? "\(l10n.actionSleep): —"
        DanasSoftTile(
            icon: "moon.zzz.fill", fill: palette.tintSleep, ink: palette.tintSleepInk, value: sleepVal,
            label: l10n.homeDanasSleepTileLabel, spokenLabel: sleepSpoken,
            palette: palette, allowsNumericTransition: allowsNumericTransition, stacked: stacked
        )

        let feedCount = summary.today.feedCount
        let feedLabel = feedCount.map { l10n.homeDanasFeedTileLabel(count: $0) } ?? l10n.homeDanasFeedsTileEmptyLabel
        let feedSpoken =
            feedCount.map { "\(l10n.homeDanasFeedCount($0)) \(l10n.homeDanasTodaySuffix)" }
            ?? "\(l10n.actionFeed): —"
        DanasSoftTile(
            icon: "drop.fill", fill: palette.tintFeed, ink: palette.tintFeedInk,
            value: feedCount.map(String.init) ?? "—", label: feedLabel, spokenLabel: feedSpoken,
            palette: palette, allowsNumericTransition: allowsNumericTransition, stacked: stacked
        )

        let wetCount = summary.today.wetDiaperCount
        let wetLabel =
            wetCount.map { l10n.homeDanasWetDiaperTileLabel(count: $0) }
            ?? l10n.homeDanasWetDiapersTileEmptyLabel
        let wetSpoken =
            wetCount.map {
                "\($0) \(l10n.homeDanasWetDiaperTileLabel(count: $0).lowercased()) \(l10n.homeDanasTodaySuffix)"
            } ?? "\(l10n.homeDanasWetDiapersTileEmptyLabel): —"
        DanasSoftTile(
            icon: "leaf.fill", fill: palette.tintDiaper, ink: palette.tintDiaperInk,
            value: wetCount.map(String.init) ?? "—", label: wetLabel, spokenLabel: wetSpoken,
            palette: palette, allowsNumericTransition: allowsNumericTransition, stacked: stacked
        )
    }
}

private struct DanasTileReadoutState: Equatable {
    let value: String
    let label: String
}

private struct DanasSoftTile: View {
    let icon: String
    let fill: Color
    let ink: Color
    let value: String
    let label: String
    let spokenLabel: String
    let palette: NurseryPalette
    let allowsNumericTransition: Bool
    let stacked: Bool

    @Environment(\.colorSchemeContrast) private var contrast

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.tileCornerRadius, style: .continuous)
        let edgeColor =
            palette.resolvedTheme == .day
            ? ink.opacity(contrast == .increased ? 0.70 : 0.16)
            : (contrast == .increased ? ink.opacity(0.60) : palette.cardRim)
        let edgeWidth: CGFloat = contrast == .increased ? 1.0 : 0.5
        let readoutState = DanasTileReadoutState(value: value, label: label)
        Group {
            if stacked {
                HStack(spacing: NotebookSpacing.sm) {
                    iconView
                    VStack(alignment: .leading, spacing: 2) {
                        valueText
                        labelText
                    }
                    .motion(.select, value: readoutState)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, NotebookSpacing.md).padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    iconView
                    valueText
                    labelText
                }
                .motion(.select, value: readoutState)
                .padding(NotebookSpacing.sm).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .background(shape.fill(fill))
        .overlay(shape.strokeBorder(edgeColor, lineWidth: edgeWidth))
        .accessibilityElement(children: .ignore).accessibilityLabel(spokenLabel)
    }

    private var iconView: some View {
        Image(systemName: icon).font(.subheadline.weight(.semibold)).symbolRenderingMode(.hierarchical)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(ink).accessibilityHidden(true)
    }

    private var valueText: some View {
        Text(value).number(.title3, weight: .bold).foregroundStyle(palette.primaryText)
            .lineLimit(1).minimumScaleFactor(0.75)
            .contentTransition(allowsNumericTransition ? .numericText() : .opacity)
    }

    private var labelText: some View {
        Text(label).font(.footnote.weight(.medium)).foregroundStyle(ink)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(.opacity)
    }
}
