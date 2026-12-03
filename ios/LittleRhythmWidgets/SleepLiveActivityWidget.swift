import AppIntents
import Foundation
import RhythmSharedBridge
import SwiftUI
import WidgetKit

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Strict privacy-preserving formatter for Lock Screen sleep Live Activity.
/// Never displays baby nickname, feed observations, diaper observations, notes, or `Dnevna nega`.
public enum SleepLockScreenText {
    public static func neutralBanner(startedClockText: String, locale: AppLocale) -> String {
        SleepLiveActivityCopy.liveStartedBanner(startedClockText: startedClockText, locale: locale)
    }

    public static func neutralTitle(locale: AppLocale) -> String { SleepLiveActivityCopy.neutralTitle(locale: locale) }

    public static func neutralStopLabel(locale: AppLocale) -> String {
        SleepLiveActivityCopy.stopActionLabel(locale: locale)
    }
}

#if canImport(ActivityKit) && os(iOS)
// Build #1 Night v3 tokens (ADR-034, Spec §1): #101413, #D2CEC4, #A8A59E, #BDB3DA, #26223A/#CFC6EA.
private enum SleepLivePalette {
    static let tokens = RitamSurfaceTokens.night
    static let background = color(hex: tokens.background)
    static let primaryText = color(hex: tokens.primaryText)
    static let mutedText = color(hex: tokens.secondaryText)
    static let accent = color(hex: tokens.tintSleepInk)
    static let padFill = color(hex: tokens.padSleepFill)
    static let padInk = color(hex: tokens.padSleepEdge)
    static let padHighContrastEdge = color(hex: tokens.padSleepHighContrastEdge)
    static let padRim = padInk.opacity(0.28)

    private static func color(hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255.0, green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}

private struct SleepLiveMascot: View {
    let size: Double
    var label: String?
    var body: some View {
        let side = CGFloat(size)
        let asset = SleepLiveActivityLayout.mascotAssetName
        Group {
            if let label {
                Image(asset).resizable().interpolation(.high).scaledToFit().accessibilityLabel(label)
            } else {
                Image(decorative: asset).resizable().interpolation(.high).scaledToFit().accessibilityHidden(true)
            }
        }
        .frame(width: side, height: side).environment(\.colorScheme, .dark).accessibilityIgnoresInvertColors(true)
    }
}

private struct SleepStopButton: View {
    @Environment(\.colorSchemeContrast) private var colorSchemeContrast
    let locale: AppLocale
    let compact: Bool
    let fullWidth: Bool

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        let isIncreased = colorSchemeContrast == .increased
        let rim = isIncreased ? SleepLivePalette.padHighContrastEdge : SleepLivePalette.padRim
        Button(intent: StopSleepLiveActivityIntent()) {
            Text(SleepLockScreenText.neutralStopLabel(locale: locale))
                .font((compact ? Font.footnote : Font.subheadline).weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(SleepLivePalette.padInk).lineLimit(1).minimumScaleFactor(0.75)
                .padding(.horizontal, compact ? 12 : 14)
                .frame(minWidth: 44, minHeight: 44).frame(maxWidth: fullWidth ? .infinity : nil)
                .background(shape.fill(SleepLivePalette.padFill))
                .overlay(shape.stroke(rim, lineWidth: isIncreased ? 1.0 : 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityInputLabels([SleepLockScreenText.neutralStopLabel(locale: locale)])
    }
}

private struct SleepCalmFinalStack: View {
    let state: SleepActivityAttributes.ContentState
    let locale: AppLocale
    let headlineFont: Font
    let spacing: CGFloat

    var body: some View {
        let spoken = SleepLiveActivityCopy.calmFinalBanner(startedClockText: state.startedClockText, locale: locale)
        VStack(alignment: .leading, spacing: spacing) {
            Text(SleepLiveActivityCopy.calmFinalHeadline(startedClockText: state.startedClockText, locale: locale))
                .font(headlineFont).fontDesign(.rounded).monospacedDigit()
                .foregroundStyle(SleepLivePalette.primaryText).lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Text(SleepLiveActivityCopy.calmFinalFootnote(locale: locale))
                .font(.footnote).fontDesign(.rounded).foregroundStyle(SleepLivePalette.mutedText)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore).accessibilityLabel(spoken)
    }
}

private struct SleepAdaptiveActionRow<Leading: View>: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    let locale: AppLocale
    let compactButton: Bool
    let showMascot: Bool
    let maxTypeSize: DynamicTypeSize
    @ViewBuilder let leading: () -> Leading

    var body: some View {
        Group {
            if dynamicTypeSize >= .xxLarge {
                VStack(alignment: .leading, spacing: compactButton ? 6 : 8) {
                    leading().frame(maxWidth: .infinity, alignment: .leading)
                    SleepStopButton(locale: locale, compact: compactButton, fullWidth: true)
                }
            } else {
                HStack(spacing: 12) {
                    if showMascot { SleepLiveMascot(size: SleepLiveActivityLayout.lockScreenMascotSize) }
                    leading().frame(maxWidth: .infinity, alignment: .leading)
                    SleepStopButton(locale: locale, compact: compactButton, fullWidth: false)
                        .fixedSize(horizontal: true, vertical: false).layoutPriority(1)
                }
            }
        }
        .dynamicTypeSize(...maxTypeSize)
    }
}

public struct SleepLiveActivityWidget: Widget {
    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: SleepActivityAttributes.self) { context in
            lockScreenBanner(state: context.state, phase: context.state.resolvedDisplayPhase(isStale: context.isStale))
        } dynamicIsland: { context in
            sleepDynamicIsland(context: context)
        }
    }

    private func lockScreenBanner(state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase) -> some View {
        LiveActivityHostReader { isStandBy in
            lockScreenRow(state: state, phase: phase, isStandBy: isStandBy)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .frame(maxWidth: .infinity, maxHeight: CGFloat(SleepLiveActivityLayout.maxLockScreenHeight))
        .activityBackgroundTint(SleepLivePalette.background)
        .activitySystemActionForegroundColor(SleepLivePalette.primaryText)
    }

    /// StandBy (`ADR-038`, Spec §6.6): no hedgehog, larger bold numbers; Night ink tint fills edge to edge.
    private func lockScreenRow(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, isStandBy: Bool
    ) -> some View {
        let locale = state.appLocale
        let cap: DynamicTypeSize = phase == .calmFinal ? .xLarge : .xxxLarge
        let showMascot = isStandBy ? LiveActivitySurfaceLayout.standByShowsMascot : true
        return SleepAdaptiveActionRow(
            locale: locale, compactButton: false, showMascot: showMascot, maxTypeSize: cap
        ) {
            if phase == .live {
                VStack(alignment: .leading, spacing: 3) {
                    Text(SleepLockScreenText.neutralBanner(startedClockText: state.startedClockText, locale: locale))
                        .font(.footnote.weight(.medium)).fontDesign(.rounded).monospacedDigit()
                        .foregroundStyle(SleepLivePalette.mutedText).lineLimit(1)
                    Text(timerInterval: state.safeTimerInterval, countsDown: false)
                        .font((isStandBy ? Font.title : Font.title3).weight(.bold))
                        .fontDesign(.rounded).monospacedDigit()
                        .contentTransition(.identity).foregroundStyle(SleepLivePalette.primaryText)
                        .multilineTextAlignment(.leading).lineLimit(1)
                }
            } else {
                SleepCalmFinalStack(
                    state: state, locale: locale,
                    headlineFont: isStandBy ? .headline.weight(.bold) : .subheadline.weight(.semibold), spacing: 3
                )
            }
        }
    }

    private func sleepDynamicIsland(context: ActivityViewContext<SleepActivityAttributes>) -> DynamicIsland {
        let state = context.state
        let locale = state.appLocale
        let phase = state.resolvedDisplayPhase(isStale: context.isStale)
        let title = SleepLockScreenText.neutralTitle(locale: locale)
        let minimalLabel =
            phase == .calmFinal
            ? SleepLiveActivityCopy.calmFinalHeadline(startedClockText: state.startedClockText, locale: locale)
            : SleepLiveActivityCopy.liveStartedBanner(startedClockText: state.startedClockText, locale: locale)
        return DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                HStack(spacing: 8) {
                    SleepLiveMascot(size: SleepLiveActivityLayout.expandedMascotSize)
                    Text(title).font(.subheadline.weight(.semibold)).fontDesign(.rounded)
                        .foregroundStyle(SleepLivePalette.accent).lineLimit(1)
                }
                .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            }
            DynamicIslandExpandedRegion(.trailing) { expandedTrailing(state: state, phase: phase, locale: locale) }
            DynamicIslandExpandedRegion(.bottom) { expandedBottom(state: state, phase: phase, locale: locale) }
        } compactLeading: {
            SleepLiveMascot(size: SleepLiveActivityLayout.compactMascotSize, label: title)
        } compactTrailing: {
            DynamicIslandWidthAdaptive {
                compactTrailingView(state: state, phase: phase, locale: locale)
            } limited: {
                limitedWidthTrailing(state: state, phase: phase, locale: locale)
            }
        } minimal: {
            SleepLiveMascot(size: SleepLiveActivityLayout.minimalMascotSize, label: minimalLabel)
        }
        .keylineTint(SleepLivePalette.accent)
    }

    private func expandedBottom(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, locale: AppLocale
    ) -> some View {
        let cap: DynamicTypeSize = phase == .calmFinal ? .large : .xxLarge
        return SleepAdaptiveActionRow(locale: locale, compactButton: true, showMascot: false, maxTypeSize: cap) {
            if phase == .live {
                Text(SleepLockScreenText.neutralBanner(startedClockText: state.startedClockText, locale: locale))
                    .font(.footnote).fontDesign(.rounded).monospacedDigit()
                    .foregroundStyle(SleepLivePalette.mutedText).lineLimit(1)
            } else {
                SleepCalmFinalStack(state: state, locale: locale, headlineFont: .footnote.weight(.semibold), spacing: 2)
            }
        }
    }

    @ViewBuilder
    private func expandedTrailing(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, locale: AppLocale
    ) -> some View {
        if phase == .live {
            Text(timerInterval: state.safeTimerInterval, countsDown: false)
                .font(.headline.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
                .contentTransition(.identity).foregroundStyle(SleepLivePalette.primaryText)
                .lineLimit(1).minimumScaleFactor(0.8).multilineTextAlignment(.trailing)
                .dynamicTypeSize(...DynamicTypeSize.xxLarge).frame(maxWidth: 92, alignment: .trailing)
        } else {
            let text = SleepLiveActivityCopy.calmFinalHeadline(
                startedClockText: state.startedClockText, locale: locale
            )
            Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                .font(.subheadline.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
                .foregroundStyle(SleepLivePalette.accent).lineLimit(1).dynamicTypeSize(...DynamicTypeSize.xxLarge)
                .accessibilityLabel(text)
        }
    }

    /// iOS 27 landscape / two activities (`ADR-038`): the ticking timer cannot fit the 28 pt circle,
    /// so live shows a moon glyph (the expanded view keeps the timer) and the calm final card keeps "8 h+".
    @ViewBuilder
    private func limitedWidthTrailing(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, locale: AppLocale
    ) -> some View {
        if phase == .live {
            let spoken = SleepLiveActivityCopy.liveStartedBanner(
                startedClockText: state.startedClockText, locale: locale
            )
            LimitedWidthGlyph(systemName: "moon.zzz.fill", color: SleepLivePalette.accent, spokenLabel: spoken)
        } else {
            Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                .font(.caption2.weight(.bold)).fontDesign(.rounded).monospacedDigit()
                .foregroundStyle(SleepLivePalette.accent).lineLimit(1).minimumScaleFactor(0.6)
                .accessibilityLabel(
                    SleepLiveActivityCopy.calmFinalHeadline(startedClockText: state.startedClockText, locale: locale)
                )
        }
    }

    private func compactTrailingView(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, locale: AppLocale
    ) -> some View {
        let spoken = SleepLiveActivityCopy.calmFinalHeadline(startedClockText: state.startedClockText, locale: locale)
        return Group {
            if phase == .live {
                Text(timerInterval: state.safeTimerInterval, countsDown: false)
                    .contentTransition(.identity).foregroundStyle(SleepLivePalette.primaryText)
            } else {
                Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                    .foregroundStyle(SleepLivePalette.accent).accessibilityLabel(spoken)
            }
        }
        .font(.caption2.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.8).multilineTextAlignment(.trailing)
        .frame(
            minWidth: CGFloat(SleepLiveActivityLayout.compactTrailingMinWidth),
            maxWidth: CGFloat(SleepLiveActivityLayout.compactTrailingMaxWidth), alignment: .trailing
        )
    }
}
#endif
