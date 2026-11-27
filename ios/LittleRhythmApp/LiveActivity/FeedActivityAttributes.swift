import Foundation

#if LR_WIDGET_EXTENSION
import RhythmSharedBridge
#else
import LittleRhythmCore
#endif

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif

/// Shared Live Activity payload for opt-in Lock Screen dual-side breastfeeding timer display.
/// Privacy boundary: deliberately excludes baby nickname, notes, and private care items.
public struct FeedActivityAttributes: Codable, Hashable, Sendable {
    public struct ContentState: Codable, Hashable, Sendable {
        public var startedAtUtc: Date
        public var startedClockText: String
        public var activeSideRaw: String
        public var isPaused: Bool
        public var timerAnchorUtc: Date
        public var pausedElapsedSeconds: Int
        public var leftSeconds: Int
        public var rightSeconds: Int
        public var localeRaw: String

        public init(
            startedAtUtc: Date,
            startedClockText: String,
            activeSideRaw: String,
            isPaused: Bool,
            timerAnchorUtc: Date,
            pausedElapsedSeconds: Int,
            leftSeconds: Int,
            rightSeconds: Int,
            localeRaw: String
        ) {
            self.startedAtUtc = startedAtUtc
            self.startedClockText = startedClockText
            self.activeSideRaw = activeSideRaw
            self.isPaused = isPaused
            self.timerAnchorUtc = timerAnchorUtc
            self.pausedElapsedSeconds = pausedElapsedSeconds
            self.leftSeconds = leftSeconds
            self.rightSeconds = rightSeconds
            self.localeRaw = localeRaw
        }

        public var activeSide: BreastSide {
            BreastSide(rawValue: activeSideRaw) == .right ? .right : .left
        }

        public var appLocale: AppLocale {
            AppLocale(rawValue: localeRaw) ?? .srLatn
        }

        public static func make(
            from draft: ActiveFeedDraft,
            locale: AppLocale,
            timeZone: TimeZone,
            now: Date = Date(),
            monotonic: MonotonicSample? = nil
        ) -> ContentState {
            let counts = draft.elapsedSeconds(at: now, monotonic: monotonic)
            let activeSideElapsed = draft.activeSide == .right ? counts.right : counts.left
            let anchor =
                draft.isPaused
                ? now
                : now.addingTimeInterval(-TimeInterval(activeSideElapsed))
            let clockText = SerbianFormatter.formatClock24(draft.startedAtUtc, in: timeZone)

            return ContentState(
                startedAtUtc: draft.startedAtUtc,
                startedClockText: clockText,
                activeSideRaw: (draft.activeSide == .right ? BreastSide.right : BreastSide.left).rawValue,
                isPaused: draft.isPaused,
                timerAnchorUtc: anchor,
                pausedElapsedSeconds: activeSideElapsed,
                leftSeconds: counts.left,
                rightSeconds: counts.right,
                localeRaw: locale.rawValue
            )
        }

        public static func formatElapsedClock(seconds: Int) -> String {
            let clamped = max(0, seconds)
            let hours = clamped / 3600
            let minutes = (clamped % 3600) / 60
            let secs = clamped % 60
            if hours > 0 {
                return String(format: "%d:%02d:%02d", hours, minutes, secs)
            }
            return String(format: "%02d:%02d", minutes, secs)
        }
    }

    public var draftId: UUID

    public init(draftId: UUID) {
        self.draftId = draftId
    }
}

#if canImport(ActivityKit) && os(iOS)
extension FeedActivityAttributes: ActivityAttributes {}
#endif
