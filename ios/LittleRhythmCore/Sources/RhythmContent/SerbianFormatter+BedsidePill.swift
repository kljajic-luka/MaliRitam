import Foundation
import RhythmDomain

/// The pill after a bedside action names exactly what was saved or started (bedside spec §5 and §7).
/// Every sentence carries the proofreader flag `home.pill`.
extension SerbianFormatter {
    /// `Pelena · mokra`, `Flašica · 120 ml`, `Spavanje · od 14:20`, `San · 1 h 2 min`.
    public static func formatBedsidePill(
        _ summary: BedsidePillSummary, volumeUnit: VolumeUnit, timeZone: TimeZone, locale: AppLocale = .srLatn
    ) -> String {
        pillParts(summary, volumeUnit: volumeUnit, timeZone: timeZone, locale: locale) {
            formatCompactDuration(seconds: TimeInterval($0))
        }
        .joined(separator: " · ")
    }

    /// The same facts for VoiceOver: no separator dot, and durations in words.
    public static func spokenBedsidePill(
        _ summary: BedsidePillSummary, volumeUnit: VolumeUnit, timeZone: TimeZone, locale: AppLocale = .srLatn
    ) -> String {
        pillParts(summary, volumeUnit: volumeUnit, timeZone: timeZone, locale: locale) { seconds in
            seconds < 60
                ? (locale == .srLatn ? "manje od minuta" : "less than a minute")
                : formatDuration(seconds: TimeInterval(seconds), locale: locale)
        }
        .joined(separator: ", ")
    }

    private static func pillParts(
        _ summary: BedsidePillSummary, volumeUnit: VolumeUnit, timeZone: TimeZone, locale: AppLocale,
        duration: (Int) -> String
    ) -> [String] {
        let serbian = locale == .srLatn
        switch summary {
        case .diaper(let type):
            return [serbian ? "Pelena" : "Diaper", pillDiaperType(type, serbian: serbian)]
        case .bottle(let volumeMl):
            return [serbian ? "Flašica" : "Bottle", formatVolume(ml: volumeMl, unit: volumeUnit, locale: locale)]
        case .nursingStarted(let side):
            let isRight = side == .right
            return serbian ? ["Dojenje", isRight ? "desna" : "leva"] : ["Nursing", isRight ? "right" : "left"]
        case .feedEnded(let seconds):
            return [serbian ? "Hranjenje" : "Feed", duration(seconds)]
        case .sleepStarted(let startedAtUtc):
            let clock = formatClock24(startedAtUtc, in: timeZone)
            return serbian ? ["Spavanje", "od \(clock)"] : ["Sleep", "from \(clock)"]
        case .sleepEnded(let seconds):
            return [serbian ? "San" : "Sleep", duration(seconds)]
        case .editSaved:
            return [serbian ? "Izmena je sačuvana" : "Change saved"]
        }
    }

    private static func pillDiaperType(_ type: DiaperType, serbian: Bool) -> String {
        switch type {
        case .wet: return serbian ? "mokra" : "wet"
        case .dirty: return serbian ? "prljava" : "dirty"
        case .both: return serbian ? "mokra i prljava" : "wet and dirty"
        }
    }
}
