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

/// Canvas-first (ADR-025) observational "Danas" telemetry driven purely by `HomeDanasSummary`.
struct HomeDanasBlock: View {
    let summary: HomeDanasSummary
    let volumeUnit: VolumeUnit
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette
    var hasActiveSleep: Bool = false
    var hasActiveFeed: Bool = false
    var isSettlingFirstLog: Bool = false

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var hasActiveTimer: Bool { hasActiveSleep || hasActiveFeed }

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if hasActiveFeed {
                DanasSecondaryRow(
                    icon: "drop.fill", iconColor: palette.tintFeedInk, title: l10n.actionFeed,
                    primaryValue: feedCompactRowValue,
                    todayTag: feedTodayTag,
                    palette: palette,
                    allowsNumericTransition: allowsNumericTransition && !summary.feedHeroPresentation().isStale
                )
            } else {
                heroSection
                    .padding(.bottom, NotebookSpacing.md)
            }
            NotebookHairlineDivider(palette: palette)
            DanasSecondaryRow(
                icon: "leaf.fill", iconColor: palette.tintDiaperInk, title: l10n.actionDiaper,
                primaryValue: diaperPrimaryValue,
                todayTag: summary.today.diaperCount.map { "\($0) \(l10n.homeDanasTodaySuffix)" },
                palette: palette, allowsNumericTransition: allowsNumericTransition
            )
            if !hasActiveSleep {
                NotebookHairlineDivider(palette: palette)
                DanasSecondaryRow(
                    icon: "moon.zzz.fill", iconColor: palette.tintSleepInk, title: l10n.actionSleep,
                    primaryValue: sleepPrimaryValue,
                    todayTag: summary.today.totalSleepSeconds.map {
                        "\(l10n.homeDanasCompactDuration(seconds: $0)) \(l10n.homeDanasTodaySuffix)"
                    },
                    palette: palette, allowsNumericTransition: allowsNumericTransition
                )
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(l10n.homeDanasTitle)
        .accessibilityIdentifier("home.danas")
    }

    private var heroSection: some View {
        let presentation = summary.feedHeroPresentation()
        let isStale = presentation.isStale
        let heroValue = feedHeroText(for: presentation)
        let detailText = feedDetailLine
        return HStack(alignment: .top, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    heroEyebrow
                    HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                        Text(heroValue)
                            .heroNumber(isStale ? .title2 : .largeTitle, weight: isStale ? .semibold : .bold)
                            .foregroundStyle(palette.primaryText)
                            .fixedSize(horizontal: false, vertical: true)
                            .contentTransition(allowsNumericTransition && !isStale ? .numericText() : .identity)
                            .motion(.number, value: heroValue)
                        if case .relative(_, let anchor?) = presentation {
                            Text(l10n.feedAnchorQualifier(anchor))
                                .font(.caption)
                                .foregroundStyle(palette.secondaryText)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel(feedHeroAccessibilityLabel)
                .accessibilityAddTraits(.isHeader)

                if let detailText {
                    Text(detailText).font(.subheadline).monospacedDigit().foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if (summary.isEmpty || isSettlingFirstLog) && !dynamicTypeSize.isAccessibilitySize {
                MascotView(
                    state: isSettlingFirstLog ? .resting : .sleeping, palette: palette, size: 56,
                    suppressContinuousMotion: hasActiveTimer || isSettlingFirstLog
                )
                .transition(.opacity)
                .animation(
                    MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock).animation,
                    value: isSettlingFirstLog
                )
            }
        }
    }

    @ViewBuilder
    private var heroEyebrow: some View {
        let label = Text(l10n.homeDanasLastFeedPrefix).font(.subheadline).foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
        let countTag = feedTodayTag.map { tag in
            Text(tag).font(.footnote).monospacedDigit().foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                .motion(.number, value: tag)
        }
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                label
                countTag
            }
        } else {
            HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                label
                if let countTag {
                    Spacer(minLength: NotebookSpacing.xs)
                    countTag
                }
            }
        }
    }

    private func feedHeroText(for presentation: HomeFeedHeroPresentation) -> String {
        switch presentation {
        case .empty: return "—"
        case .relative(let elapsedSeconds, _): return l10n.homeDanasRelativeTime(seconds: elapsedSeconds)
        case .staleAbsolute(let effectiveDateUtc):
            return SerbianFormatter.formatAbsoluteShortDateTime(
                effectiveDateUtc, referenceDate: summary.generatedAtUtc,
                displayTimeZone: timeZone, locale: l10n.locale
            )
        }
    }

    private var feedHeroValue: String { feedHeroText(for: summary.feedHeroPresentation()) }

    private var feedCompactRowValue: String {
        guard let lastFeed = summary.lastFeed else { return "—" }
        let primary = feedHeroValue
        if let side = lastFeed.breastSide { return "\(primary) · \(l10n.sideName(side))" }
        if let volumeMl = lastFeed.volumeMl {
            return "\(primary) · \(SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale))"
        }
        return primary
    }

    private var feedTodayTag: String? {
        summary.today.feedCount.map { "\(l10n.homeDanasFeedCount($0)) \(l10n.homeDanasTodaySuffix)" }
    }

    private var feedHeroAccessibilityLabel: String {
        let base = "\(l10n.homeDanasLastFeedPrefix) · \(feedHeroValue)"
        return feedTodayTag.map { "\(base), \($0)" } ?? base
    }

    private var feedDetailLine: String? {
        guard let lastFeed = summary.lastFeed else { return nil }
        switch lastFeed.method {
        case .bottle:
            guard let volumeMl = lastFeed.volumeMl else { return l10n.homeDanasBottleLabel }
            let volume = SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale)
            return "\(l10n.homeDanasBottleLabel) · \(volume)"
        case .breast:
            guard let side = lastFeed.breastSide else { return l10n.feedMethodBreast }
            return "\(l10n.feedMethodBreast) · \(l10n.homeDanasSideDetail(side))"
        case nil:
            if let volumeMl = lastFeed.volumeMl {
                return SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale)
            }
            return summary.lastRecordedBreastSide.map { "\(l10n.feedLastSideMemory) \(l10n.sideName($0))" }
        }
    }

    private var diaperPrimaryValue: String {
        guard let lastDiaper = summary.lastDiaper else { return "—" }
        let relative = l10n.homeDanasRelativeTime(seconds: lastDiaper.elapsedSeconds)
        return lastDiaper.diaperType.map { "\(relative) · \(l10n.homeDanasDiaperTypeLabel($0))" } ?? relative
    }

    private var sleepPrimaryValue: String {
        guard let sleepState = summary.sleepState else { return "—" }
        switch sleepState {
        case .active(_, let elapsed):
            return "\(l10n.homeDanasSleepActive) · \(l10n.homeDanasCompactDuration(seconds: elapsed))"
        case .lastEnded(_, _, let sinceEnded, let duration):
            let relative = l10n.homeDanasRelativeTime(seconds: sinceEnded)
            return "\(relative) · \(l10n.homeDanasCompactDuration(seconds: duration))"
        }
    }
}

private struct DanasSecondaryRow: View {
    let icon: String
    let iconColor: Color
    let title: String
    let primaryValue: String
    let todayTag: String?
    let palette: NurseryPalette
    let allowsNumericTransition: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    HStack(spacing: NotebookSpacing.xs) {
                        iconView
                        titleText
                    }
                    valueText
                    todayTagText
                }
            } else {
                HStack(alignment: .firstTextBaseline, spacing: NotebookSpacing.xs) {
                    iconView
                    titleText
                    valueText
                    Spacer(minLength: NotebookSpacing.xs)
                    todayTagText
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, NotebookSpacing.sm)
        .accessibilityElement(children: .combine)
    }

    private var iconView: some View {
        Image(systemName: icon)
            .font(.subheadline.weight(.regular)).symbolRenderingMode(.hierarchical)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge).foregroundStyle(iconColor)
            .frame(minWidth: 20, alignment: .center).accessibilityHidden(true)
    }

    private var titleText: some View {
        Text(title).font(.subheadline).foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true).layoutPriority(1)
    }

    private var valueText: some View {
        Text(primaryValue).font(.body).monospacedDigit().foregroundStyle(palette.primaryText)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(allowsNumericTransition ? .numericText() : .identity)
            .motion(.number, value: primaryValue)
    }

    @ViewBuilder
    private var todayTagText: some View {
        if let todayTag {
            Text(todayTag).font(.footnote).monospacedDigit().foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
