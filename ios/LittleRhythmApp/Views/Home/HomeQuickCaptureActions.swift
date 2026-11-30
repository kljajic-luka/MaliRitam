import LittleRhythmCore
import SwiftUI

/// Build #1 pinned thumb-zone 3-pad log deck (`ADR-034`, Spec §6.1):
/// 64 pt pads, icon above label, 8 pt gaps, 3 pt Day key edge / Night tinted rim,
/// `"Završi san"` while sleep runs, Voice Control `.accessibilityInputLabels`, AX3+ vertical stack.
struct HomeQuickCaptureActions: View {
    let hasActiveSleep: Bool
    var hasActiveFeed: Bool = false
    var suggestedNextBreastSide: BreastSide?
    var showFeedPadHint: Bool = false
    var isSubmitting: Bool = false
    let l10n: L10n
    let palette: NurseryPalette
    let onOpenCapture: (CaptureSheetKind) -> Void
    var onStopSleepTimer: (() -> Void)?
    var onStartFeedTimer: (() -> Void)?
    var onStartSleepTimer: (() -> Void)?
    var onDismissFeedPadHint: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorSchemeContrast) private var contrast
    @Environment(\.motionClock) private var clock

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let selectMotion = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
        VStack(spacing: 0) {
            NotebookHairlineDivider(palette: palette)
            VStack(spacing: NotebookSpacing.xs) {
                if showFeedPadHint {
                    HomeFeedPadHintStrip(l10n: l10n, palette: palette, onDismiss: onDismissFeedPadHint)
                        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .bottom)))
                }
                if stacked {
                    VStack(spacing: NotebookSpacing.xs) { pads(stacked: true) }
                } else {
                    HStack(spacing: NotebookSpacing.xs) { pads(stacked: false) }
                }
            }
            .animation(selectMotion.animation, value: showFeedPadHint)
            .padding(.horizontal, NotebookSpacing.screenInset).padding(.vertical, NotebookSpacing.xs)
        }
        .background(palette.background)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: HomePinnedDockHeightKey.self, value: proxy.size.height)
            }
        }
    }

    @ViewBuilder
    private func pads(stacked: Bool) -> some View {
        let hiContrast = contrast == .increased
        let feedTokens = palette.padTokens(for: .feed, increasedContrast: hiContrast)
        let diaperTokens = palette.padTokens(for: .diaper, increasedContrast: hiContrast)
        let sleepTokens = palette.padTokens(for: .sleep, increasedContrast: hiContrast)
        let sleepTitle = hasActiveSleep ? l10n.homeSleepPadStopAction : l10n.actionSleep
        let sleepInputs = hasActiveSleep ? l10n.homePadStopSleepInputLabels : l10n.homePadSleepInputLabels

        Button {
            onOpenCapture(.feed)
        } label: {
            HomeLogPadLabel(
                icon: "drop.fill", title: l10n.actionFeed, tokens: feedTokens, palette: palette, stacked: stacked)
        }
        .buttonStyle(BedsidePadButtonStyle())
        .holdForTimerAction(
            isEnabled: !hasActiveFeed,
            title: l10n.homeStartNursingTimerMenuAction(side: suggestedNextBreastSide ?? .left),
            symbol: "timer", action: onStartFeedTimer
        )
        .accessibilityLabel(l10n.actionFeed).accessibilityInputLabels(l10n.homePadFeedInputLabels)
        .accessibilityIdentifier("home.action.feed")

        Button {
            onOpenCapture(.diaper)
        } label: {
            HomeLogPadLabel(
                icon: "leaf.fill", title: l10n.actionDiaper, tokens: diaperTokens, palette: palette, stacked: stacked)
        }
        .buttonStyle(BedsidePadButtonStyle())
        .accessibilityLabel(l10n.actionDiaper).accessibilityInputLabels(l10n.homePadDiaperInputLabels)
        .accessibilityIdentifier("home.action.diaper")

        Button {
            if hasActiveSleep, let onStopSleepTimer {
                onStopSleepTimer()
            } else {
                onOpenCapture(hasActiveSleep ? .editActiveSleep : .sleep)
            }
        } label: {
            HomeLogPadLabel(
                icon: hasActiveSleep ? "moon.stars.fill" : "moon.zzz.fill",
                title: sleepTitle, tokens: sleepTokens, palette: palette, stacked: stacked
            )
        }
        .buttonStyle(BedsidePadButtonStyle(playsPressInHaptic: !hasActiveSleep))
        .disabled(hasActiveSleep && isSubmitting)
        .holdForTimerAction(
            isEnabled: !hasActiveSleep, title: l10n.homeStartSleepTimerMenuAction,
            symbol: "moon.stars.fill", action: onStartSleepTimer
        )
        .accessibilityLabel(sleepTitle).accessibilityInputLabels(sleepInputs)
        .accessibilityIdentifier("home.action.sleep")
    }
}

private struct HomeLogPadLabel: View {
    let icon: String
    let title: String
    let tokens: NurseryPadTokens
    let palette: NurseryPalette
    let stacked: Bool

    var body: some View {
        Group {
            if stacked {
                HStack(spacing: NotebookSpacing.sm) {
                    iconView
                    Text(title).titleRounded(.headline, weight: .bold).foregroundStyle(tokens.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, NotebookSpacing.md).padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.padMinHeight, alignment: .leading)
            } else {
                VStack(spacing: NotebookSpacing.xxs) {
                    iconView
                    Text(title).titleRounded(.subheadline, weight: .bold).foregroundStyle(tokens.ink)
                        .lineLimit(1).minimumScaleFactor(0.75)
                }
                .padding(.horizontal, NotebookSpacing.xs).padding(.vertical, NotebookSpacing.xs)
                .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.padMinHeight)
            }
        }
        .bedsidePadSurface(tokens: tokens, palette: palette)
    }

    private var iconView: some View {
        Image(systemName: icon).font(.title3.weight(.semibold)).symbolRenderingMode(.hierarchical)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(tokens.ink).accessibilityHidden(true)
    }
}
