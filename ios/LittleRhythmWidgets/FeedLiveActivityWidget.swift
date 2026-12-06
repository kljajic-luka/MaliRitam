import AppIntents
import Foundation
import RhythmSharedBridge
import SwiftUI
import WidgetKit

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Strict privacy-preserving formatter for Lock Screen breastfeeding Live Activity.
/// Never displays baby nickname, notes, or private care items.
public enum FeedLockScreenText {
    public static func sideBanner(side: BreastSide, locale: AppLocale) -> String {
        switch (side, locale) {
        case (.right, .srLatn): return "Dojenje · Desna"
        case (_, .srLatn): return "Dojenje · Leva"
        case (.right, .en): return "Nursing · Right"
        case (_, .en): return "Nursing · Left"
        }
    }

    public static func title(locale: AppLocale) -> String {
        locale == .srLatn ? "Dojenje" : "Nursing"
    }

    public static func pausedBadge(locale: AppLocale) -> String {
        locale == .srLatn ? "Pauzirano" : "Paused"
    }

    public static func switchLabel(locale: AppLocale) -> String {
        locale == .srLatn ? "Promeni" : "Switch"
    }

    public static func saveLabel(locale: AppLocale) -> String {
        locale == .srLatn ? "Sačuvaj" : "Save"
    }

    public static func pauseAccessibilityLabel(isPaused: Bool, locale: AppLocale) -> String {
        switch (isPaused, locale) {
        case (true, .srLatn): return "Nastavi"
        case (false, .srLatn): return "Pauziraj"
        case (true, .en): return "Resume"
        case (false, .en): return "Pause"
        }
    }

    public static func compactSideInitial(side: BreastSide, locale: AppLocale) -> String {
        switch (side, locale) {
        case (.right, .srLatn): return "D"
        case (.right, .en): return "R"
        default: return "L"
        }
    }
}

#if canImport(ActivityKit) && os(iOS)
public struct FeedLiveActivityWidget: Widget {
    // Night v3 (#101413, #161B1A, #E4E6E1, #A3AEA7, warm sand #E5C3A6, #2C3532 — ADR-031)
    private static let nightInkBackground = Color(red: 16.0 / 255.0, green: 20.0 / 255.0, blue: 19.0 / 255.0)
    private static let nightSurface = Color(red: 22.0 / 255.0, green: 27.0 / 255.0, blue: 26.0 / 255.0)
    private static let nightPrimaryText = Color(red: 228.0 / 255.0, green: 230.0 / 255.0, blue: 225.0 / 255.0)
    private static let nightSecondaryText = Color(red: 163.0 / 255.0, green: 174.0 / 255.0, blue: 167.0 / 255.0)
    // #E5C3A6 warm sand
    private static let nightAccent = Color(red: 229.0 / 255.0, green: 195.0 / 255.0, blue: 166.0 / 255.0)
    private static let nightBorder = Color(red: 44.0 / 255.0, green: 53.0 / 255.0, blue: 50.0 / 255.0)

    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: FeedActivityAttributes.self) { context in
            let locale = context.state.appLocale
            let side = context.state.activeSide

            // StandBy (`ADR-038`, Spec §6.6): larger bold timer; Night ink tint fills edge to edge.
            LiveActivityHostReader { isStandBy in
                HStack(spacing: 10) {
                    Image(systemName: "drop.fill")
                        .font(.title3)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Self.nightAccent)
                        .accessibilityHidden(true)

                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Text(FeedLockScreenText.sideBanner(side: side, locale: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Self.nightPrimaryText)
                                .lineLimit(1)

                            if context.state.isPaused {
                                Text(FeedLockScreenText.pausedBadge(locale: locale))
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Self.nightAccent)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(
                                        Capsule(style: .continuous)
                                            .fill(Self.nightSurface)
                                    )
                                    .overlay(
                                        Capsule(style: .continuous)
                                            .stroke(Self.nightBorder, lineWidth: 1)
                                    )
                            }
                        }

                        timerView(state: context.state)
                            .font(isStandBy ? .title2.weight(.bold) : .headline.weight(.semibold))
                            .monospacedDigit()
                            .foregroundStyle(Self.nightPrimaryText)
                    }

                    Spacer(minLength: 6)

                    HStack(spacing: 8) {
                        Button(intent: SwitchBreastSideLiveActivityIntent()) {
                            Text(FeedLockScreenText.switchLabel(locale: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Self.nightPrimaryText)
                                .padding(.horizontal, 12)
                                .frame(minWidth: 44, minHeight: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Self.nightSurface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Self.nightBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)

                        Button(intent: StopFeedLiveActivityIntent()) {
                            Text(FeedLockScreenText.saveLabel(locale: locale))
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Self.nightInkBackground)
                                .padding(.horizontal, 12)
                                .frame(minWidth: 44, minHeight: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Self.nightAccent)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Self.nightBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .activityBackgroundTint(Self.nightInkBackground)
            .activitySystemActionForegroundColor(Self.nightPrimaryText)
        } dynamicIsland: { context in
            let locale = context.state.appLocale
            let side = context.state.activeSide

            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(
                        FeedLockScreenText.sideBanner(side: side, locale: locale),
                        systemImage: "drop.fill"
                    )
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Self.nightAccent)
                    .lineLimit(1)
                }

                DynamicIslandExpandedRegion(.trailing) {
                    timerView(state: context.state)
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Self.nightPrimaryText)
                }

                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        Button(intent: PauseResumeFeedLiveActivityIntent()) {
                            Image(systemName: context.state.isPaused ? "play.fill" : "pause.fill")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Self.nightPrimaryText)
                                .frame(minWidth: 44, minHeight: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Self.nightSurface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Self.nightBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(
                            FeedLockScreenText.pauseAccessibilityLabel(
                                isPaused: context.state.isPaused,
                                locale: locale
                            )
                        )

                        Button(intent: SwitchBreastSideLiveActivityIntent()) {
                            Text(FeedLockScreenText.switchLabel(locale: locale))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Self.nightPrimaryText)
                                .padding(.horizontal, 10)
                                .frame(minWidth: 44, minHeight: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Self.nightSurface)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Self.nightBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)

                        Spacer(minLength: 4)

                        Button(intent: StopFeedLiveActivityIntent()) {
                            Text(FeedLockScreenText.saveLabel(locale: locale))
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(Self.nightInkBackground)
                                .padding(.horizontal, 12)
                                .frame(minWidth: 44, minHeight: 44)
                                .background(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .fill(Self.nightAccent)
                                )
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                                        .stroke(Self.nightBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            } compactLeading: {
                DynamicIslandWidthAdaptive {
                    HStack(spacing: 3) {
                        Image(systemName: "drop.fill")
                            .font(.caption2)
                            .symbolRenderingMode(.hierarchical)
                            .foregroundStyle(Self.nightAccent)
                            .accessibilityHidden(true)
                        Text(FeedLockScreenText.compactSideInitial(side: side, locale: locale))
                            .font(.caption2.weight(.bold))
                            .foregroundStyle(Self.nightPrimaryText)
                    }
                } limited: {
                    LimitedWidthGlyph(
                        systemName: "drop.fill", color: Self.nightAccent,
                        spokenLabel: FeedLockScreenText.title(locale: locale)
                    )
                }
            } compactTrailing: {
                DynamicIslandWidthAdaptive {
                    timerView(state: context.state)
                        .monospacedDigit()
                        .foregroundStyle(context.state.isPaused ? Self.nightSecondaryText : Self.nightPrimaryText)
                } limited: {
                    limitedWidthTrailing(state: context.state, locale: locale)
                }
            } minimal: {
                Image(systemName: "drop.fill")
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(Self.nightAccent)
                    .accessibilityLabel(FeedLockScreenText.title(locale: locale))
            }
            .keylineTint(Self.nightAccent)
        }
    }

    /// iOS 27 landscape / two activities (`ADR-038`): side initial instead of the timer, or a pause glyph
    /// (meaning never depends on colour); the expanded view keeps the timer.
    @ViewBuilder
    private func limitedWidthTrailing(state: FeedActivityAttributes.ContentState, locale: AppLocale) -> some View {
        if state.isPaused {
            LimitedWidthGlyph(
                systemName: "pause.fill", color: Self.nightSecondaryText,
                spokenLabel: FeedLockScreenText.pausedBadge(locale: locale)
            )
        } else {
            Text(FeedLockScreenText.compactSideInitial(side: state.activeSide, locale: locale))
                .font(.caption.weight(.bold)).fontDesign(.rounded)
                .foregroundStyle(Self.nightPrimaryText).lineLimit(1)
                .accessibilityLabel(FeedLockScreenText.sideBanner(side: state.activeSide, locale: locale))
        }
    }

    @ViewBuilder
    private func timerView(state: FeedActivityAttributes.ContentState) -> some View {
        if state.isPaused {
            Text(FeedActivityAttributes.ContentState.formatElapsedClock(seconds: state.pausedElapsedSeconds))
        } else {
            Text(state.timerAnchorUtc, style: .timer)
        }
    }
}
#endif
