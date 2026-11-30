import Foundation

#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

private enum SleepContentStateCodingKeys: String, CodingKey {
    case startedAtUtc
    case timerEndAtUtc
    case startedClockText
    case localeRaw
    case phase
}

/// Shared Live Activity payload for opt-in Lock Screen sleep display.
/// Privacy boundary: deliberately excludes baby nickname, feed, and diaper details.
public struct SleepActivityAttributes: Codable, Hashable, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var startedAtUtc: Date
        public var timerEndAtUtc: Date
        public var startedClockText: String
        public var localeRaw: String
        public var phase: LiveActivityPhase

        public init(
            startedAtUtc: Date,
            timerEndAtUtc: Date? = nil,
            startedClockText: String,
            localeRaw: String,
            phase: LiveActivityPhase = .live
        ) {
            self.startedAtUtc = startedAtUtc
            self.timerEndAtUtc =
                timerEndAtUtc ?? startedAtUtc.addingTimeInterval(LiveActivityPhase.calmFinalThresholdSeconds)
            self.startedClockText = startedClockText
            self.localeRaw = localeRaw
            self.phase = phase
        }

        public init(from decoder: Decoder) throws {
            let box = try decoder.container(keyedBy: SleepContentStateCodingKeys.self)
            let started = try box.decode(Date.self, forKey: .startedAtUtc)
            self.startedAtUtc = started
            self.timerEndAtUtc =
                try box.decodeIfPresent(Date.self, forKey: .timerEndAtUtc)
                ?? started.addingTimeInterval(LiveActivityPhase.calmFinalThresholdSeconds)
            self.startedClockText = try box.decode(String.self, forKey: .startedClockText)
            self.localeRaw = try box.decode(String.self, forKey: .localeRaw)
            self.phase = try box.decodeIfPresent(LiveActivityPhase.self, forKey: .phase) ?? .live
        }

        public func encode(to encoder: Encoder) throws {
            var box = encoder.container(keyedBy: SleepContentStateCodingKeys.self)
            try box.encode(startedAtUtc, forKey: .startedAtUtc)
            try box.encode(timerEndAtUtc, forKey: .timerEndAtUtc)
            try box.encode(startedClockText, forKey: .startedClockText)
            try box.encode(localeRaw, forKey: .localeRaw)
            try box.encode(phase, forKey: .phase)
        }

        public var appLocale: AppLocale { AppLocale(rawValue: localeRaw) ?? .srLatn }

        /// Safe `ClosedRange<Date>` for `Text(timerInterval:countsDown:)`.
        public var safeTimerInterval: ClosedRange<Date> {
            startedAtUtc...max(timerEndAtUtc, startedAtUtc.addingTimeInterval(1))
        }

        public func resolvedDisplayPhase(isStale: Bool) -> LiveActivityPhase {
            LiveActivityPhase.resolvedDisplayPhase(statePhase: phase, isStale: isStale)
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
