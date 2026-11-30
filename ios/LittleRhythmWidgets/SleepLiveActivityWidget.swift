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

    public static func neutralTitle(locale: AppLocale) -> String {
        SleepLiveActivityCopy.neutralTitle(locale: locale)
    }

    public static func neutralStopLabel(locale: AppLocale) -> String {
        SleepLiveActivityCopy.stopActionLabel(locale: locale)
    }
}

#if canImport(ActivityKit) && os(iOS)
public struct SleepLiveActivityWidget: Widget {
    // Build #1 Night v3 tokens (ADR-034, Spec §1): #101413 canvas, #D2CEC4 ink, #A8A59E muted,
    // #BDB3DA dusty lavender accent, and #26223A / #CFC6EA tonal sleep action pad.
    private static let nightTokens = RitamSurfaceTokens.night
    private static let nightBackground = color(hex: nightTokens.background)
    private static let nightPrimaryText = color(hex: nightTokens.primaryText)
    private static let nightMutedText = color(hex: nightTokens.secondaryText)
    private static let nightAccent = color(hex: nightTokens.tintSleepInk)
    private static let nightPadFill = color(hex: nightTokens.padSleepFill)
    private static let nightPadInk = color(hex: nightTokens.padSleepEdge)
    private static let nightPadRim = nightPadInk.opacity(0.28)

    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: SleepActivityAttributes.self) { context in
            lockScreenBanner(context: context)
        } dynamicIsland: { context in
            sleepDynamicIsland(context: context)
        }
    }

    private func sleepDynamicIsland(context: ActivityViewContext<SleepActivityAttributes>) -> DynamicIsland {
        let locale = context.state.appLocale
        let displayPhase = context.state.resolvedDisplayPhase(isStale: context.isStale)
        return DynamicIsland {
            DynamicIslandExpandedRegion(.leading) { expandedLeading(locale: locale) }
            DynamicIslandExpandedRegion(.trailing) {
                expandedTrailing(state: context.state, phase: displayPhase, locale: locale)
            }
            DynamicIslandExpandedRegion(.bottom) {
                expandedBottom(state: context.state, phase: displayPhase, locale: locale)
            }
        } compactLeading: {
            sleepingMascot(size: SleepLiveActivityLayout.compactMascotSize)
        } compactTrailing: {
            compactTrailingView(state: context.state, phase: displayPhase, locale: locale)
        } minimal: {
            sleepingMascot(size: SleepLiveActivityLayout.minimalMascotSize)
        }
        .keylineTint(Self.nightAccent)
    }

    private func lockScreenBanner(context: ActivityViewContext<SleepActivityAttributes>) -> some View {
        let locale = context.state.appLocale
        let displayPhase = context.state.resolvedDisplayPhase(isStale: context.isStale)
        return HStack(spacing: 12) {
            sleepingMascot(size: SleepLiveActivityLayout.lockScreenMascotSize)
            lockScreenStatusColumn(state: context.state, phase: displayPhase, locale: locale)
                .frame(maxWidth: .infinity, alignment: .leading)
            stopSleepButton(locale: locale, compact: false).layoutPriority(1)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 14)
        .frame(maxWidth: .infinity, maxHeight: CGFloat(SleepLiveActivityLayout.maxLockScreenHeight))
        .activityBackgroundTint(Self.nightBackground)
        .activitySystemActionForegroundColor(Self.nightPrimaryText)
    }

    @ViewBuilder
    private func lockScreenStatusColumn(
        state: SleepActivityAttributes.ContentState,
        phase: LiveActivityPhase,
        locale: AppLocale
    ) -> some View {
        if phase == .live {
            VStack(alignment: .leading, spacing: 3) {
                Text(SleepLockScreenText.neutralBanner(startedClockText: state.startedClockText, locale: locale))
                    .font(.footnote.weight(.medium)).fontDesign(.rounded).foregroundStyle(Self.nightMutedText)
                    .lineLimit(1)
                Text(timerInterval: state.safeTimerInterval, countsDown: false)
                    .font(.title3.weight(.bold)).fontDesign(.rounded).monospacedDigit()
                    .foregroundStyle(Self.nightPrimaryText).multilineTextAlignment(.leading).lineLimit(1)
            }
        } else {
            calmFinalTextStack(state: state, locale: locale, headlineFont: .subheadline.weight(.semibold), spacing: 3)
        }
    }

    private func expandedLeading(locale: AppLocale) -> some View {
        HStack(spacing: 8) {
            sleepingMascot(size: SleepLiveActivityLayout.expandedMascotSize)
            Text(SleepLockScreenText.neutralTitle(locale: locale))
                .font(.subheadline.weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(Self.nightAccent).lineLimit(1)
        }
    }

    @ViewBuilder
    private func expandedTrailing(
        state: SleepActivityAttributes.ContentState,
        phase: LiveActivityPhase,
        locale: AppLocale
    ) -> some View {
        if phase == .live {
            Text(timerInterval: state.safeTimerInterval, countsDown: false)
                .font(.headline.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
                .foregroundStyle(Self.nightPrimaryText).lineLimit(1)
                .multilineTextAlignment(.trailing).frame(maxWidth: 92, alignment: .trailing)
        } else {
            Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                .font(.subheadline.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
                .foregroundStyle(Self.nightAccent).lineLimit(1)
        }
    }

    private func expandedBottom(
        state: SleepActivityAttributes.ContentState,
        phase: LiveActivityPhase,
        locale: AppLocale
    ) -> some View {
        HStack(spacing: 12) {
            Group {
                if phase == .live {
                    Text(SleepLockScreenText.neutralBanner(startedClockText: state.startedClockText, locale: locale))
                        .font(.footnote).fontDesign(.rounded).foregroundStyle(Self.nightMutedText).lineLimit(1)
                } else {
                    calmFinalTextStack(
                        state: state, locale: locale, headlineFont: .footnote.weight(.semibold), spacing: 2
                    )
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            stopSleepButton(locale: locale, compact: true).layoutPriority(1)
        }
    }

    private func calmFinalTextStack(
        state: SleepActivityAttributes.ContentState,
        locale: AppLocale,
        headlineFont: Font,
        spacing: CGFloat
    ) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(SleepLiveActivityCopy.calmFinalHeadline(startedClockText: state.startedClockText, locale: locale))
                .font(headlineFont).fontDesign(.rounded).foregroundStyle(Self.nightPrimaryText)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
            Text(SleepLiveActivityCopy.calmFinalFootnote(locale: locale))
                .font(.footnote).foregroundStyle(Self.nightMutedText)
                .lineLimit(2).fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            SleepLiveActivityCopy.calmFinalBanner(startedClockText: state.startedClockText, locale: locale)
        )
    }

    private func compactTrailingView(
        state: SleepActivityAttributes.ContentState,
        phase: LiveActivityPhase,
        locale: AppLocale
    ) -> some View {
        Group {
            if phase == .live {
                Text(timerInterval: state.safeTimerInterval, countsDown: false)
                    .foregroundStyle(Self.nightPrimaryText)
            } else {
                Text(SleepLiveActivityCopy.compactOverEightHours(locale: locale))
                    .foregroundStyle(Self.nightAccent)
            }
        }
        .font(.caption2.weight(.semibold)).fontDesign(.rounded).monospacedDigit()
        .lineLimit(1).minimumScaleFactor(0.8).multilineTextAlignment(.trailing)
        .frame(
            minWidth: CGFloat(SleepLiveActivityLayout.compactTrailingMinWidth),
            maxWidth: CGFloat(SleepLiveActivityLayout.compactTrailingMaxWidth),
            alignment: .trailing
        )
    }

    private func stopSleepButton(locale: AppLocale, compact: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: 14, style: .continuous)
        return Button(intent: StopSleepLiveActivityIntent()) {
            Text(SleepLockScreenText.neutralStopLabel(locale: locale))
                .font((compact ? Font.footnote : Font.subheadline).weight(.semibold)).fontDesign(.rounded)
                .foregroundStyle(Self.nightPadInk).lineLimit(1).fixedSize(horizontal: true, vertical: false)
                .padding(.horizontal, compact ? 12 : 14)
                .frame(minWidth: 44, minHeight: 44)
                .background(shape.fill(Self.nightPadFill))
                .overlay(shape.stroke(Self.nightPadRim, lineWidth: 0.5))
        }
        .buttonStyle(.plain)
    }

    private func sleepingMascot(size: Double) -> some View {
        let side = CGFloat(size)
        return Image(decorative: SleepLiveActivityLayout.mascotAssetName)
            .resizable().interpolation(.high).scaledToFit()
            .frame(width: side, height: side)
            .environment(\.colorScheme, .dark)
            .accessibilityHidden(true).accessibilityIgnoresInvertColors(true)
    }

    private static func color(hex: UInt32) -> Color {
        Color(
            red: Double((hex >> 16) & 0xFF) / 255.0,
            green: Double((hex >> 8) & 0xFF) / 255.0,
            blue: Double(hex & 0xFF) / 255.0
        )
    }
}
#endif
