import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Calm Premium (ADR-024) observational "Danas" block driven purely by `HomeDanasSummary`.
struct HomeDanasBlock: View {
    let summary: HomeDanasSummary
    let volumeUnit: VolumeUnit
    let l10n: L10n
    let palette: NurseryPalette
    let hasActiveTimer: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var allowsNumericTransition: Bool {
        MotionResolver.resolve(.number, reduceMotion: reduceMotion, clock: clock).allowsNumericTransition
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            heroSection.padding(NotebookSpacing.md)
            NotebookHairlineDivider(palette: palette)
            DanasSecondaryRow(
                icon: "leaf.fill", iconColor: palette.tintDiaperInk, title: l10n.actionDiaper,
                primaryValue: diaperPrimaryValue,
                todayTag: summary.today.diaperCount.map { "\($0) \(l10n.homeDanasTodaySuffix)" },
                palette: palette, allowsNumericTransition: allowsNumericTransition
            )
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
        .notebookLedgerSurface(palette: palette)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("home.danas")
    }

    private var heroSection: some View {
        let heroText = feedHeroLine
        let detailText = feedDetailLine
        return HStack(alignment: .top, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                heroHeader
                Text(heroText)
                    .heroNumber(.title2, weight: .bold).foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(allowsNumericTransition ? .numericText() : .identity)
                    .motion(.number, value: heroText)
                if let detailText {
                    Text(detailText)
                        .font(.subheadline).monospacedDigit().foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                } else if summary.isEmpty {
                    Text(l10n.homeDanasEmptyHint)
                        .font(.subheadline).foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            if summary.isEmpty && !dynamicTypeSize.isAccessibilitySize {
                HomeEmptyMascotSlot(palette: palette, hasActiveTimer: hasActiveTimer)
            }
        }
    }

    @ViewBuilder
    private var heroHeader: some View {
        let title = Text(l10n.homeDanasTitle)
            .titleRounded(.subheadline, weight: .semibold)
            .foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
        let countTag = summary.today.feedCount.map { count in
            Text(
                dynamicTypeSize.isAccessibilitySize
                    ? "\(count) \(l10n.homeDanasTodaySuffix)" : "· \(count) \(l10n.homeDanasTodaySuffix)"
            )
            .font(.footnote).monospacedDigit().foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(allowsNumericTransition ? .numericText() : .identity)
            .motion(.number, value: count)
        }
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                title
                countTag
            }
        } else {
            HStack(spacing: NotebookSpacing.xs) {
                title
                countTag
            }
        }
    }

    private var feedHeroLine: String {
        guard let lastFeed = summary.lastFeed else { return "\(l10n.homeDanasLastFeedPrefix) · —" }
        return "\(l10n.homeDanasLastFeedPrefix) · \(l10n.homeDanasRelativeTime(seconds: lastFeed.elapsedSeconds))"
    }

    private var feedDetailLine: String? {
        guard let lastFeed = summary.lastFeed else { return nil }
        switch lastFeed.method {
        case .bottle:
            var parts = [l10n.homeDanasBottleLabel]
            if let volumeMl = lastFeed.volumeMl {
                parts.append(SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: l10n.locale))
            }
            return parts.joined(separator: " · ")
        case .breast:
            var parts = [l10n.feedMethodBreast]
            if let side = lastFeed.breastSide { parts.append(l10n.homeDanasSideDetail(side)) }
            return parts.joined(separator: " · ")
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
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.sm)
        .accessibilityElement(children: .combine)
    }

    private var iconView: some View {
        Image(systemName: icon)
            .font(.subheadline.weight(.regular)).symbolRenderingMode(.hierarchical)
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(iconColor).frame(minWidth: 20, alignment: .center).accessibilityHidden(true)
    }
    private var titleText: some View {
        Text(title).font(.subheadline).foregroundStyle(palette.secondaryText)
    }
    private var valueText: some View {
        Text(primaryValue)
            .font(.body).monospacedDigit().foregroundStyle(palette.primaryText)
            .fixedSize(horizontal: false, vertical: true)
            .contentTransition(allowsNumericTransition ? .numericText() : .identity)
            .motion(.number, value: primaryValue)
    }
    @ViewBuilder private var todayTagText: some View {
        if let todayTag {
            Text(todayTag)
                .font(.footnote).monospacedDigit().foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// Reserved empty-state slot for gouache hedgehog 02 sleeping pose (`design/mascot/README.md`).
/// Shown ONLY when `HomeDanasSummary.isEmpty == true`; assets (`mascot_sleeping_day`/`_night`) land in Session 11.
private struct HomeEmptyMascotSlot: View {
    let palette: NurseryPalette
    let hasActiveTimer: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    private var assetName: String {
        palette.resolvedTheme == .night ? "mascot_sleeping_night" : "mascot_sleeping_day"
    }
    private var hasDeliveredMascotAsset: Bool {
        #if canImport(UIKit)
        return UIImage(named: assetName) != nil
        #else
        return false
        #endif
    }

    var body: some View {
        let resolved = MotionResolver.resolve(.idle, reduceMotion: reduceMotion, clock: clock)
        let shouldBreathe = hasDeliveredMascotAsset && resolved.allowsIdleBreathe && !hasActiveTimer
        Group {
            if shouldBreathe {
                slotArtwork.phaseAnimator([false, true]) { content, expanded in
                    content.scaleEffect(expanded ? resolved.idleBreatheMaxScale : 1.0)
                } animation: { _ in
                    resolved.animation
                }
            } else {
                slotArtwork
            }
        }
        .frame(width: 56, height: 56).allowsHitTesting(false).accessibilityHidden(true)
    }

    @ViewBuilder private var slotArtwork: some View {
        if hasDeliveredMascotAsset {
            Image(assetName).resizable().scaledToFit().accessibilityHidden(true)
        } else {
            ZStack {
                Circle().fill(palette.tintSleep)
                Image(systemName: "moon.zzz.fill")
                    .font(.title3.weight(.regular)).symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.tintSleepInk).accessibilityHidden(true)
            }
        }
    }
}
