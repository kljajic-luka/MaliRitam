import AppIntents
import Foundation
import RhythmSharedBridge
import SwiftUI
import WidgetKit

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Strict privacy-preserving formatter for Lock Screen sleep Live Activity.
/// Never displays baby nickname, feed observations, or diaper observations.
public enum SleepLockScreenText {
    public static func neutralBanner(startedClockText: String, locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return "Spavanje · od \(startedClockText)"
        case .en:
            return "Sleep · since \(startedClockText)"
        }
    }

    public static func neutralTitle(locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return "Spavanje"
        case .en:
            return "Sleep"
        }
    }

    public static func neutralStopLabel(locale: AppLocale) -> String {
        switch locale {
        case .srLatn:
            return "Zaustavi"
        case .en:
            return "Stop"
        }
    }
}

#if canImport(ActivityKit) && os(iOS)
public struct SleepLiveActivityWidget: Widget {
    // Night v3 (#101413, #E4E6E1, dusty lavender #BDB3DA, #2C3532 — ADR-031)
    private static let nightInkBackground = Color(red: 16.0 / 255.0, green: 20.0 / 255.0, blue: 19.0 / 255.0)
    private static let nightPrimaryText = Color(red: 228.0 / 255.0, green: 230.0 / 255.0, blue: 225.0 / 255.0)
    private static let nightAccent = Color(red: 189.0 / 255.0, green: 179.0 / 255.0, blue: 218.0 / 255.0)  // #BDB3DA dusty lavender
    private static let nightBorder = Color(red: 44.0 / 255.0, green: 53.0 / 255.0, blue: 50.0 / 255.0)

    public init() {}

    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: SleepActivityAttributes.self) { context in
            HStack(spacing: 12) {
                Image(systemName: "moon.zzz")
                    .font(.title3)
                    .foregroundStyle(Self.nightAccent)

                VStack(alignment: .leading, spacing: 4) {
                    Text(
                        SleepLockScreenText.neutralBanner(
                            startedClockText: context.state.startedClockText,
                            locale: context.state.appLocale
                        )
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Self.nightPrimaryText)

                    Text(context.state.startedAtUtc, style: .timer)
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Self.nightPrimaryText)
                }

                Spacer(minLength: 8)

                Button(intent: StopSleepLiveActivityIntent()) {
                    Text(SleepLockScreenText.neutralStopLabel(locale: context.state.appLocale))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Self.nightInkBackground)
                        .padding(.horizontal, 14)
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
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .activityBackgroundTint(Self.nightInkBackground)
            .activitySystemActionForegroundColor(Self.nightPrimaryText)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label(
                        SleepLockScreenText.neutralTitle(locale: context.state.appLocale),
                        systemImage: "moon.zzz"
                    )
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Self.nightAccent)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(context.state.startedAtUtc, style: .timer)
                        .font(.headline.weight(.semibold))
                        .monospacedDigit()
                        .foregroundStyle(Self.nightPrimaryText)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 12) {
                        Text(
                            SleepLockScreenText.neutralBanner(
                                startedClockText: context.state.startedClockText,
                                locale: context.state.appLocale
                            )
                        )
                        .font(.footnote)
                        .foregroundStyle(Self.nightPrimaryText)

                        Spacer(minLength: 8)

                        Button(intent: StopSleepLiveActivityIntent()) {
                            Text(SleepLockScreenText.neutralStopLabel(locale: context.state.appLocale))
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
                Image(systemName: "moon.zzz")
                    .foregroundStyle(Self.nightAccent)
            } compactTrailing: {
                Text(context.state.startedAtUtc, style: .timer)
                    .monospacedDigit()
                    .foregroundStyle(Self.nightPrimaryText)
            } minimal: {
                Image(systemName: "moon.zzz")
                    .foregroundStyle(Self.nightAccent)
            }
            .keylineTint(Self.nightAccent)
        }
    }
}
#endif
