import Foundation
import LittleRhythmCore

extension L10n {
    // MARK: - Weekly Change Card & Ritam "Ova nedelja" (FD #27, spec §4)

    public var weeklyChangeTitle: String { pick("Ova nedelja", "This week") }
    public var weeklyChangePreviousWeekTitle: String { pick("Prošla nedelja", "The week before") }
    public var ritamSectionDay: String { pick("Dan", "Day") }
    public var ritamSectionThisWeek: String { pick("Ova nedelja", "This week") }

    public var weeklyChangeNotEnoughTitle: String {
        pick(
            "Nema dovoljno uporedivih noći za poređenje ove dve nedelje.",
            "Not enough comparable nights to compare these two weeks."
        )
    }
    public var weeklyChangeNotEnoughEvenings: String {
        pick(
            "Nema dovoljno uporedivih večeri za poređenje ove dve nedelje.",
            "Not enough comparable evenings to compare these two weeks."
        )
    }

    public var weeklyChangeWhyAction: String { pick("Zašto?", "Why?") }
    public var weeklyChangeFooter: String {
        pick("Prikazano je samo ono što je zabeleženo.", "Showing only what's been recorded.")
    }
    public var weeklyChangeOpenAction: String { pick("Pogledaj noći i večeri", "View nights and evenings") }
    public var weeklyChangeDismissAction: String { pick("Sakrij", "Hide") }
    public var weeklyChangeDismissA11yLabel: String {
        pick("Sakrij karticu do sledeće nedelje", "Hide card until next week")
    }
    public var weeklyChangeNoNightsDash: String { "—" }

    public func weeklyChangeDuration(_ minutes: Int) -> String {
        let clamped = max(0, minutes)
        let hours = clamped / 60
        let mins = clamped % 60
        if hours > 0 && mins > 0 {
            return String(format: "%d h %02d min", hours, mins)
        }
        if hours > 0 {
            return "\(hours) h"
        }
        return "\(mins) min"
    }

    public func weeklyChangeObservationText(_ observation: WeeklyChangeObservation) -> String {
        switch observation {
        case .longestSleepBeforeMidnight(
            let currentCount, let currentTotal, let previousCount, let previousTotal
        ):
            return pick(
                "U \(currentCount) od \(currentTotal) noći sa zabeleženim snom, najduži zabeleženi san "
                    + "je počeo pre ponoći. Prošle nedelje: \(previousCount) od \(previousTotal).",
                "On \(currentCount) of \(currentTotal) nights with sleep logged, the longest recorded "
                    + "stretch started before midnight. The week before: \(previousCount) of \(previousTotal)."
            )
        case .longestSleepLength(let currentMinutes, let previousMinutes, _, _):
            let currText = weeklyChangeDuration(currentMinutes)
            let prevText = weeklyChangeDuration(previousMinutes)
            return pick(
                "Najduži zabeleženi san ove nedelje: \(currText). Prošle nedelje: \(prevText).",
                "Longest recorded sleep this week: \(currText). The week before: \(prevText)."
            )
        case .eveningFeedCluster(let currentCount, let currentTotal, let previousCount, let previousTotal):
            return pick(
                "U \(currentCount) od \(currentTotal) večeri sa zabeleženim hranjenjima, između 18 i 22 h "
                    + "zabeležena su 3 ili više hranjenja. Prošle nedelje: \(previousCount) od \(previousTotal).",
                "On \(currentCount) of \(currentTotal) evenings with feeds logged, 3 or more feeds were "
                    + "recorded between 18:00 and 22:00. The week before: \(previousCount) of \(previousTotal)."
            )
        }
    }

    /// The rule behind `"Zašto?"`: how many logged nights and evenings each week needs, beside what it has, plus
    /// both logging rates when the 30% guard leaves a fact out.
    public func weeklyChangeWhyLines(report: WeeklyChangeReport) -> [String] {
        let sleep = report.sleepSummary
        let evening = report.eveningSummary
        let currNights = weekWhyFraction(
            sleep.currentQualifyingNights, of: report.currentWeek.nightsSoFar, empty: weekNoNightPassedYet)
        let prevNights = weekWhyFraction(
            sleep.previousQualifyingNights, of: report.previousWeek.nightsSoFar, empty: weekNoNightPassedYet)
        let currEvenings = weekWhyFraction(
            evening.currentQualifyingEvenings, of: report.currentWeek.eveningsSoFar, empty: weekNoEveningPassedYet)
        let prevEvenings = weekWhyFraction(
            evening.previousQualifyingEvenings, of: report.previousWeek.eveningsSoFar, empty: weekNoEveningPassedYet)
        var lines = [
            pick(
                "Noći sa zabeleženim snom (najmanje 4 po nedelji): ova nedelja \(currNights) · "
                    + "prošla nedelja \(prevNights).",
                "Nights with sleep logged (at least 4 per week): this week \(currNights) · "
                    + "the week before \(prevNights)."
            ),
            pick(
                "Večeri sa zabeleženim hranjenjima (najmanje 4 po nedelji): ova nedelja \(currEvenings) · "
                    + "prošla nedelja \(prevEvenings).",
                "Evenings with feeds logged (at least 4 per week): this week \(currEvenings) · "
                    + "the week before \(prevEvenings)."
            ),
        ]
        if sleep.suppressionReason == .loggingRateShifted {
            lines.append(
                weekWhyRateLine(
                    subjectSr: "noći sa snom", subjectEn: "night with sleep",
                    current: sleep.currentEntriesPerQualifyingDay, previous: sleep.previousEntriesPerQualifyingDay
                )
            )
        }
        if evening.suppressionReason == .loggingRateShifted {
            lines.append(
                weekWhyRateLine(
                    subjectSr: "večeri sa hranjenjima", subjectEn: "evening with feeds",
                    current: evening.currentEntriesPerQualifyingDay, previous: evening.previousEntriesPerQualifyingDay
                )
            )
        }
        return lines
    }

    private func weekWhyRateLine(
        subjectSr: String, subjectEn: String, current: Double, previous: Double
    ) -> String {
        let currRate = formatRate(current)
        let prevRate = formatRate(previous)
        return pick(
            "Broj unosa po \(subjectSr) razlikuje se za više od 30% (ova nedelja: \(currRate) · "
                + "prošla: \(prevRate)).",
            "Logged entries per \(subjectEn) differ by more than 30% (this week: \(currRate) · "
                + "the week before: \(prevRate))."
        )
    }

    /// Why the longest sleep is left out of `Ova nedelja`, in the report's own terms. `nil` while it is compared.
    public func weeklyChangeLeftOut(sleep: WeeklyChangeSleepSummary) -> String? {
        guard let reason = sleep.suppressionReason else { return nil }
        guard reason == .loggingRateShifted else { return weeklyChangeNotEnoughTitle }
        return pick(
            "Broj unosa po noći sa snom razlikuje se za više od 30%.",
            "Logged entries per night with sleep differ by more than 30%."
        )
    }

    /// Why the evening feeds are left out of `Ova nedelja`. `nil` while they are compared.
    public func weeklyChangeLeftOut(evening: WeeklyChangeEveningSummary) -> String? {
        guard let reason = evening.suppressionReason else { return nil }
        guard reason == .loggingRateShifted else { return weeklyChangeNotEnoughEvenings }
        return pick(
            "Broj unosa po večeri sa hranjenjima razlikuje se za više od 30%.",
            "Logged entries per evening with feeds differ by more than 30%."
        )
    }

    private func weekWhyFraction(_ count: Int, of total: Int, empty: String) -> String {
        total > 0 ? weekCount(count, of: total) : "— \(empty)"
    }

    public func weeklyChangeShortWeekday(date: Date, timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let weekday = calendar.component(.weekday, from: date)
        switch weekday {
        case 1: return pick("Ned", "Sun")
        case 2: return pick("Pon", "Mon")
        case 3: return pick("Uto", "Tue")
        case 4: return pick("Sre", "Wed")
        case 5: return pick("Čet", "Thu")
        case 6: return pick("Pet", "Fri")
        default: return pick("Sub", "Sat")
        }
    }

    public func weeklyChangeNightA11y(
        night: WeeklyChangeNightRecord,
        evening: WeeklyChangeEveningRecord?,
        now: Date,
        timeZone: TimeZone
    ) -> String {
        let dayLabel = SerbianFormatter.formatDayHeading(
            for: night.dateKey, now: now, timeZone: timeZone, locale: locale
        )
        var parts: [String] = [dayLabel]
        if let stretch = night.longestStretch {
            parts.append(
                pick(
                    "najduži san \(weeklyChangeDuration(stretch.durationMinutes))",
                    "longest sleep \(weeklyChangeDuration(stretch.durationMinutes))"
                )
            )
        } else {
            parts.append(pick("nema zabeleženog noćnog sna", "no night sleep logged"))
        }
        if let evening, evening.feedCount > 0 {
            parts.append(
                pick(
                    "večernjih hranjenja: \(evening.feedCount)",
                    "evening feeds: \(evening.feedCount)"
                )
            )
        }
        return parts.joined(separator: ", ")
    }

    private func formatRate(_ value: Double) -> String {
        let formatted = String(format: "%.1f", value)
        return locale == .srLatn ? formatted.replacingOccurrences(of: ".", with: ",") : formatted
    }
}
