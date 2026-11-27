import Foundation

#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Shared Live Activity payload for opt-in Lock Screen sleep display.
/// Privacy boundary: deliberately excludes baby nickname, feed, and diaper details.
public struct SleepActivityAttributes: Codable, Hashable, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var startedAtUtc: Date
        public var startedClockText: String
        public var localeRaw: String

        public init(
            startedAtUtc: Date,
            startedClockText: String,
            localeRaw: String
        ) {
            self.startedAtUtc = startedAtUtc
            self.startedClockText = startedClockText
            self.localeRaw = localeRaw
        }

        public var appLocale: AppLocale {
            AppLocale(rawValue: localeRaw) ?? .srLatn
        }
    }

    public var draftId: UUID

    public init(draftId: UUID) {
        self.draftId = draftId
    }
}

#if canImport(ActivityKit) && os(iOS)
extension SleepActivityAttributes: ActivityAttributes {}
#endif
