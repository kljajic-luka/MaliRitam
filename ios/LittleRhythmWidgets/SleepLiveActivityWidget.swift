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
    var body: some View {
        let side = CGFloat(size)
        Image(decorative: SleepLiveActivityLayout.mascotAssetName)
            .resizable().interpolation(.high).scaledToFit().frame(width: side, height: side)
            .environment(\.colorScheme, .dark).accessibilityHidden(true).accessibilityIgnoresInvertColors(true)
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
                .frame(minWidth: 44, maxWidth: fullWidth ? .infinity : nil, minHeight: 44)
                .background(shape.fill(SleepLivePalette.padFill))
                .overlay(shape.stroke(rim, lineWidth: isIncreased ? 1.0 : 0.5))
        }
        .buttonStyle(.plain)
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
                .font(headlineFont).fontDesign(.rounded).foregroundStyle(SleepLivePalette.primaryText)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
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
            if dynamicTypeSize.isAccessibilitySize {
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
        let locale = state.appLocale
        return SleepAdaptiveActionRow(
            locale: locale, compactButton: false, showMascot: true, maxTypeSize: .accessibility2
        ) {
            if phase == .live {
                VStack(alignment: .leading, spacing: 3) {
                    Text(SleepLockScreenText.neutralBanner(startedClockText: state.startedClockText, locale: locale))
                        .font(.footnote.weight(.medium)).fontDesign(.rounded)
                        .foregroundStyle(SleepLivePalette.mutedText).lineLimit(1)
                    Text(timerInterval: state.safeTimerInterval, countsDown: false)
                        .font(.title3.weight(.bold)).fontDesign(.rounded).monospacedDigit()
                        .contentTransition(.identity).foregroundStyle(SleepLivePalette.primaryText)
                        .multilineTextAlignment(.leading).lineLimit(1)
                }
            } else {
                SleepCalmFinalStack(
                    state: state, locale: locale, headlineFont: .subheadline.weight(.semibold), spacing: 3
                )
            }
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: CGFloat(SleepLiveActivityLayout.maxLockScreenHeight))
        .activityBackgroundTint(SleepLivePalette.background)
        .activitySystemActionForegroundColor(SleepLivePalette.primaryText)
    }

    private func sleepDynamicIsland(context: ActivityViewContext<SleepActivityAttributes>) -> DynamicIsland {
        let locale = context.state.appLocale
        let displayPhase = context.state.resolvedDisplayPhase(isStale: context.isStale)
        let minimalLabel =
            displayPhase == .calmFinal
            ? SleepLiveActivityCopy.calmFinalHeadline(startedClockText: context.state.startedClockText, locale: locale)
            : SleepLiveActivityCopy.liveStartedBanner(startedClockText: context.state.startedClockText, locale: locale)
        return DynamicIsland {
            DynamicIslandExpandedRegion(.leading) {
                HStack(spacing: 8) {
                    SleepLiveMascot(size: SleepLiveActivityLayout.expandedMascotSize)
                    Text(SleepLockScreenText.neutralTitle(locale: locale))
                        .font(.subheadline.weight(.semibold)).fontDesign(.rounded)
                        .foregroundStyle(SleepLivePalette.accent).lineLimit(1)
                }
            }
            DynamicIslandExpandedRegion(.trailing) {
                expandedTrailing(state: context.state, phase: displayPhase, locale: locale)
            }
            DynamicIslandExpandedRegion(.bottom) {
                expandedBottom(state: context.state, phase: displayPhase, locale: locale)
            }
        } compactLeading: {
            SleepLiveMascot(size: SleepLiveActivityLayout.compactMascotSize)
        } compactTrailing: {
            compactTrailingView(state: context.state, phase: displayPhase, locale: locale)
        } minimal: {
            SleepLiveMascot(size: SleepLiveActivityLayout.minimalMascotSize)
                .accessibilityElement(children: .ignore).accessibilityLabel(minimalLabel)
        }
        .keylineTint(SleepLivePalette.accent)
    }

    private func expandedBottom(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, locale: AppLocale
    ) -> some View {
        SleepAdaptiveActionRow(locale: locale, compactButton: true, showMascot: false, maxTypeSize: .accessibility1) {
            if phase == .live {
                Text(SleepLockScreenText.neutralBanner(startedClockText: state.startedClockText, locale: locale))
                    .font(.footnote).fontDesign(.rounded).foregroundStyle(SleepLivePalette.mutedText).lineLimit(1)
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
                .lineLimit(1).multilineTextAlignment(.trailing).frame(maxWidth: 92, alignment: .trailing)
        } else {
            let finalHeadline = SleepLiveActivityCopy.calmFinalHeadline(
                startedClockText: state.startedClockText, locale: locale
            )
            Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                .font(.subheadline.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
                .foregroundStyle(SleepLivePalette.accent).lineLimit(1).accessibilityLabel(finalHeadline)
        }
    }

    private func compactTrailingView(
        state: SleepActivityAttributes.ContentState, phase: LiveActivityPhase, locale: AppLocale
    ) -> some View {
        let finalHeadline = SleepLiveActivityCopy.calmFinalHeadline(
            startedClockText: state.startedClockText, locale: locale
        )
        return Group {
            if phase == .live {
                Text(timerInterval: state.safeTimerInterval, countsDown: false)
                    .contentTransition(.identity).foregroundStyle(SleepLivePalette.primaryText)
            } else {
                Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                    .foregroundStyle(SleepLivePalette.accent).accessibilityLabel(finalHeadline)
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
