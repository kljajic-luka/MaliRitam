import Foundation
import RhythmDomain

/// Pure 8-hour lifecycle phase for the Lock Screen sleep Live Activity (`ADR-034`, Spec §6.5).
public enum LiveActivityPhase: String, Codable, Hashable, Sendable {
    case live
    case calmFinal

    /// 7 h 45 m (`27_900` s): switch to `.calmFinal` 15 minutes before iOS's 8-hour cutoff.
    public static let calmFinalThresholdSeconds: TimeInterval = (7 * 60 + 45) * 60
    /// 8 h 00 m (`28_800` s): iOS maximum active duration before ActivityKit ends a Live Activity.
    public static let systemLiveLimitSeconds: TimeInterval = 8 * 60 * 60

    public static func phase(forElapsedSeconds elapsedSeconds: TimeInterval) -> LiveActivityPhase {
        elapsedSeconds >= calmFinalThresholdSeconds ? .calmFinal : .live
    }

    public static func resolve(startedAtUtc: Date, at now: Date) -> LiveActivityPhase {
        phase(forElapsedSeconds: max(0, now.timeIntervalSince(startedAtUtc)))
    }

    /// Honors `context.isStale` so ActivityKit switches to `.calmFinal` at `staleDate` even when suspended.
    public static func resolvedDisplayPhase(statePhase: LiveActivityPhase, isStale: Bool) -> LiveActivityPhase {
        (statePhase == .calmFinal || isStale) ? .calmFinal : .live
    }
}

/// Pure schedule snapshot for syncing and scheduling a sleep Live Activity without ActivityKit.
public struct SleepLiveActivitySchedule: Equatable, Sendable {
    public let phase: LiveActivityPhase
    public let elapsedSeconds: TimeInterval
    public let timerAnchorUtc: Date
    public let calmFinalAtUtc: Date
    public let staleDate: Date?
    public let secondsUntilCalmFinal: TimeInterval?

    /// Safe `ClosedRange<Date>` for native SwiftUI `Text(timerInterval:countsDown:)`.
    public var timerInterval: ClosedRange<Date> {
        timerAnchorUtc...max(calmFinalAtUtc, timerAnchorUtc.addingTimeInterval(1))
    }

    public static func evaluate(startedAtUtc: Date, at now: Date) -> SleepLiveActivitySchedule {
        evaluate(elapsedSeconds: max(0, now.timeIntervalSince(startedAtUtc)), at: now)
    }

    public static func evaluate(
        draft: ActiveSleepDraft, at now: Date, monotonic: MonotonicSample? = nil
    ) -> SleepLiveActivitySchedule {
        evaluate(elapsedSeconds: draft.elapsedSeconds(at: now, monotonic: monotonic), at: now)
    }

    public static func evaluate(elapsedSeconds: TimeInterval, at now: Date) -> SleepLiveActivitySchedule {
        let clampedElapsed = max(0, elapsedSeconds)
        let resolvedPhase = LiveActivityPhase.phase(forElapsedSeconds: clampedElapsed)
        let anchor = now.addingTimeInterval(-clampedElapsed)
        let transitionDate = anchor.addingTimeInterval(LiveActivityPhase.calmFinalThresholdSeconds)
        let isLive = resolvedPhase == .live
        return SleepLiveActivitySchedule(
            phase: resolvedPhase, elapsedSeconds: clampedElapsed,
            timerAnchorUtc: anchor, calmFinalAtUtc: transitionDate,
            staleDate: isLive ? transitionDate : nil,
            secondsUntilCalmFinal: isLive ? max(0, LiveActivityPhase.calmFinalThresholdSeconds - clampedElapsed) : nil
        )
    }
}

/// Shared layout and budget constants for the sleep Live Activity (`ADR-034`, Spec §6.5).
public enum SleepLiveActivityLayout {
    public static let compactTrailingMinWidth: Double = 44.0
    public static let compactTrailingMaxWidth: Double = 52.0
    public static let maxLockScreenHeight: Double = 160.0
    public static let maxPayloadBytes: Int = 4096
    public static let lockScreenMascotSize: Double = 40.0
    public static let expandedMascotSize: Double = 28.0
    public static let compactMascotSize: Double = 20.0
    public static let minimalMascotSize: Double = 18.0
    public static let mascotAssetName = "mascot_liveactivity_sleep"
}

/// Shared system-surface bounds for the sleep and feed Live Activities on iOS 27 (`FD #25` part 2, `ADR-038`).
public enum LiveActivitySurfaceLayout {
    /// When `isDynamicIslandLimitedInWidth` is true (landscape, iPhone Duo, two Live Activities),
    /// each compact and minimal view must fit inside this circle, so ticking timers give way to one glyph.
    public static let limitedWidthCircleDiameter: Double = 28.0
    /// Glyph and hedgehog side inside the limited-width circle (leaves breathing room on the round edge).
    public static let limitedWidthGlyphSize: Double = 18.0
    /// StandBy (no widget container background) drops the hedgehog and shows large bold numbers (Spec §6.6).
    public static let standByShowsMascot = false
}

/// Privacy-preserving bilingual copy for the sleep Live Activity (`ADR-034`, Spec §6.5 & §8).
public enum SleepLiveActivityCopy {
    public static func liveStartedBanner(startedClockText: String, locale: AppLocale) -> String {
        let fallback = locale == .srLatn ? "Spava od %@" : "Sleeping since %@"
        let format = locale.localizedCopy("liveActivity.sleep.started", fallback: fallback)
        return String(format: format, startedClockText)
    }

    public static func calmFinalHeadline(startedClockText: String, locale: AppLocale) -> String {
        let fallback = locale == .srLatn ? "Spava od %@ · više od 8 h" : "Sleeping since %@ · over 8 h"
        let format = locale.localizedCopy("liveActivity.sleep.calmFinalHeadline", fallback: fallback)
        return String(format: format, startedClockText)
    }

    public static func calmFinalFootnote(locale: AppLocale) -> String {
        let fallback = locale == .srLatn ? "Tačno vreme vidiš u aplikaciji" : "Exact time is in the app"
        return locale.localizedCopy("liveActivity.sleep.calmFinalFootnote", fallback: fallback)
    }

    public static func calmFinalBanner(startedClockText: String, locale: AppLocale) -> String {
        "\(calmFinalHeadline(startedClockText: startedClockText, locale: locale)) · \(calmFinalFootnote(locale: locale))"
    }

    public static func neutralTitle(locale: AppLocale) -> String { locale == .srLatn ? "Spavanje" : "Sleep" }
    public static func stopActionLabel(locale: AppLocale) -> String {
        let fallback = locale == .srLatn ? "Završi san" : "End sleep"
        return locale.localizedCopy("liveActivity.sleep.stop", fallback: fallback)
    }
    public static func compactOverEightHours(locale _: AppLocale) -> String { "8 h+" }
}
