import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - Ritam Concept C (Build #1 Session R7, Spec §6.2 & FD #15)

    public var ritamWindowTonight: String { pick("Noćas · od 18:00", "Tonight · since 18:00") }
    public var ritamWindowToday: String { pick("Danas · od ponoći", "Today · since midnight") }
    public var ritamWindowSinceMidnightSuffix: String { pick("od ponoći", "since midnight") }
    public var ritamWindowSwitchAccessibilityLabel: String { pick("Opseg prikaza za danas", "Today's display window") }

    public func ritamReturnToCurrentAction(isNightCalm: Bool) -> String {
        isNightCalm ? pick("Noćas", "Tonight") : pick("Danas", "Today")
    }

    public var ritamLegendSleep: String { pick("San", "Sleep") }
    public var ritamLegendFeed: String { pick("Hranjenje", "Feed") }
    public var ritamLegendDiaper: String { pick("Pelena", "Diaper") }

    public var ritamSummaryNightPrefix: String { pick("noć", "night") }
    public var ritamSummaryDayPrefix: String { pick("dan", "day") }
    public var ritamSummaryLongestPrefix: String { pick("najduži", "longest") }
    public var ritamSummarySleepingSince: String { pick("spava od", "sleeping since") }
    public var ritamSummaryForDurationPrefix: String { pick("već", "for") }

    public var ritamEventSleepTag: String { pick("san", "sleep") }
    public var ritamEventFeedTag: String { pick("hranjenje", "feed") }
    public var ritamEventDiaperTag: String { pick("pelena", "diaper") }

    public var ritamHintTapDayOrArc: String { pick("Dodirni dan ili luk sna", "Tap a day or sleep arc") }
    public var ritamStripSectionTitle: String { pick("Poslednjih 7 dana", "Last 7 days") }
    public var ritamHistoryEntryTitle: String { pick("Svi zapisi", "All entries") }
    public var ritamHistoryEntrySubtitle: String {
        pick("Otvori hronološku listu svih unosa", "Open the chronological list of all entries")
    }

    public var ritamA11yRingLabel: String { pick("24-časovni krug ritma", "24-hour rhythm ring") }
    public var ritamA11yRingHint: String {
        pick(
            "Dodirni luk ili prevuci duž kruga za detalje po satu",
            "Tap an arc or drag along the ring for hourly details"
        )
    }
    public var ritamA11yAudioGraphXAxis: String { pick("Sat", "Hour") }
    public var ritamA11yAudioGraphYAxis: String { pick("Minuti sna", "Sleep minutes") }
    public var ritamA11ySleepSeriesName: String { pick("San po satu", "Sleep by hour") }

    public func ritamCenterSubline(hasSleep: Bool, feedCount: Int, diaperCount: Int) -> String {
        var parts: [String] = []
        if hasSleep { parts.append(rhythmClockSleepUnit) }
        if feedCount > 0 { parts.append(ritamFeedCountShort(feedCount)) }
        if parts.isEmpty && diaperCount > 0 { parts.append(ritamDiaperCountShort(diaperCount)) }
        return parts.isEmpty ? rhythmClockNoRecordsShort : parts.joined(separator: " · ")
    }

    public func ritamFeedCountShort(_ count: Int) -> String {
        if locale == .srLatn {
            return SerbianFormatter.formatPlural(count: count, one: "hranjenje", few: "hranjenja", many: "hranjenja")
        }
        return count == 1 ? "1 feed" : "\(count) feeds"
    }

    public func ritamDiaperCountShort(_ count: Int) -> String {
        if locale == .srLatn {
            return SerbianFormatter.formatPlural(count: count, one: "pelena", few: "pelene", many: "pelena")
        }
        return count == 1 ? "1 diaper" : "\(count) diapers"
    }

    public func ritamWindowTitle(mode: RhythmConceptCDisplayMode, dayLabel: String) -> String {
        switch mode {
        case .tonight:
            return ritamWindowTonight
        case .calendarDay(let index):
            if index == 0 { return ritamWindowToday }
            return "\(dayLabel) · \(ritamWindowSinceMidnightSuffix)"
        }
    }

    public func ritamCompactMinutes(_ minutes: Int) -> String {
        homeDanasCompactDuration(seconds: TimeInterval(max(0, minutes) * 60))
    }

    public func ritamSplitSummaryLine(snapshot: RhythmConceptCSnapshot, timeZone: TimeZone) -> String {
        if let activeStart = snapshot.activeSleepStartedAtUtc {
            let started = SerbianFormatter.formatClock24(activeStart, in: timeZone)
            let sleepingPart = "\(ritamSummarySleepingSince) \(started)"
            if snapshot.longestSleepMinutes > 0 {
                let longest = ritamCompactMinutes(snapshot.longestSleepMinutes)
                return "\(sleepingPart) · \(ritamSummaryLongestPrefix) \(longest)"
            }
            return sleepingPart
        }
        guard snapshot.totalSleepMinutes > 0 else { return "—" }
        var parts: [String] = []
        if snapshot.nightSleepMinutes > 0 {
            parts.append("\(ritamSummaryNightPrefix) \(ritamCompactMinutes(snapshot.nightSleepMinutes))")
        }
        if snapshot.daySleepMinutes > 0 {
            parts.append("\(ritamSummaryDayPrefix) \(ritamCompactMinutes(snapshot.daySleepMinutes))")
        }
        if snapshot.longestSleepMinutes > 0 {
            parts.append("\(ritamSummaryLongestPrefix) \(ritamCompactMinutes(snapshot.longestSleepMinutes))")
        }
        return parts.isEmpty ? "—" : parts.joined(separator: " · ")
    }
}
