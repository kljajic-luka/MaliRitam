import Foundation
import RhythmDomain

/// Pure, deterministic, gender-neutral Serbian Ekavica/Latinica and English formatter.
public enum SerbianFormatter {
    private static let monthsSr = [
        "jan", "feb", "mar", "apr", "maj", "jun",
        "jul", "avg", "sep", "okt", "nov", "dec",
    ]

    private static let monthsEn = [
        "Jan", "Feb", "Mar", "Apr", "May", "Jun",
        "Jul", "Aug", "Sep", "Oct", "Nov", "Dec",
    ]

    private static let weekdaysSr = [
        "Nedelja", "Ponedeljak", "Utorak", "Sreda", "Četvrtak", "Petak", "Subota",
    ]

    private static let weekdaysEn = [
        "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday",
    ]

    /// Selects the grammatically correct Serbian Slavic plural form:
    /// - `one`: 1, 21, 31... (except 11)
    /// - `few`: 2-4, 22-24... (except 12-14)
    /// - `many`: 0, 5-20, 25-30...
    public static func pluralForm(
        count: Int,
        one: String,
        few: String,
        many: String
    ) -> String {
        let absVal = abs(count)
        let mod100 = absVal % 100
        let mod10 = absVal % 10
        if mod10 == 1 && mod100 != 11 {
            return one
        }
        if (2...4).contains(mod10) && !(12...14).contains(mod100) {
            return few
        }
        return many
    }

    public static func formatPlural(
        count: Int,
        one: String,
        few: String,
        many: String
    ) -> String {
        "\(count) \(pluralForm(count: count, one: one, few: few, many: many))"
    }

    /// Formats hour counts cleanly (`1 sat`, `2 sata`, `5 sati`, `24 sata`).
    public static func formatHoursCount(_ hours: Int, locale: AppLocale = .srLatn) -> String {
        switch locale {
        case .srLatn:
            return formatPlural(count: hours, one: "sat", few: "sata", many: "sati")
        case .en:
            return abs(hours) == 1 ? "\(hours) hour" : "\(hours) hours"
        }
    }

    public static func mlToOz(_ ml: Int) -> Double {
        (VolumeUnit.mlToOz(ml) * 10.0).rounded() / 10.0
    }

    public static func ozToMl(_ oz: Double) -> Int {
        VolumeUnit.ozToMl(oz)
    }

    public static func formatVolume(
        ml: Int,
        unit: VolumeUnit,
        locale: AppLocale = .srLatn
    ) -> String {
        switch unit {
        case .ml:
            return "\(ml) ml"
        case .oz:
            let oz = mlToOz(ml)
            let formatted = String(format: "%.1f", oz)
            let localized = locale == .srLatn ? formatted.replacingOccurrences(of: ".", with: ",") : formatted
            return "\(localized) oz"
        }
    }

    public static func formatClock24(_ date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
    }

    public static func formatUtcOffset(_ offsetSeconds: Int) -> String {
        let sign = offsetSeconds >= 0 ? "+" : "-"
        let absSec = abs(offsetSeconds)
        let hours = absSec / 3600
        let minutes = (absSec % 3600) / 60
        return String(format: "UTC%@%02d:%02d", sign, hours, minutes)
    }

    public static func formatDuration(
        seconds: TimeInterval,
        locale: AppLocale = .srLatn
    ) -> String {
        if seconds > 0 && seconds < 30 {
            return "< 1 min"
        }
        let totalMinutes = max(0, Int((seconds / 60.0).rounded()))
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60

        switch locale {
        case .srLatn:
            if hours == 0 {
                return formatPlural(count: minutes, one: "minut", few: "minuta", many: "minuta")
            }
            let hStr = formatPlural(count: hours, one: "sat", few: "sata", many: "sati")
            if minutes == 0 {
                return hStr
            }
            let mStr = formatPlural(count: minutes, one: "minut", few: "minuta", many: "minuta")
            return "\(hStr) i \(mStr)"

        case .en:
            if hours == 0 {
                return "\(minutes) min"
            }
            if minutes == 0 {
                return "\(hours) hr"
            }
            return "\(hours) hr \(minutes) min"
        }
    }

    public static func formatDayHeading(
        for dateKey: String,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale = .srLatn
    ) -> String {
        guard let dayDate = DevelopmentalStage.parseIsoCalendarDate(dateKey, in: timeZone) else {
            return dateKey
        }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let dayStart = calendar.startOfDay(for: dayDate)
        let nowStart = calendar.startOfDay(for: now)
        let dayDiff = calendar.dateComponents([.day], from: dayStart, to: nowStart).day ?? 0

        if dayDiff == 0 {
            return locale == .srLatn ? "Danas" : "Today"
        }
        if dayDiff == 1 {
            return locale == .srLatn ? "Juče" : "Yesterday"
        }

        let comps = calendar.dateComponents([.weekday, .month, .day], from: dayStart)
        let weekdayIdx = max(0, min(6, (comps.weekday ?? 1) - 1))
        let monthIdx = max(0, min(11, (comps.month ?? 1) - 1))
        let dayNum = comps.day ?? 1

        switch locale {
        case .srLatn:
            return "\(weekdaysSr[weekdayIdx]), \(dayNum). \(monthsSr[monthIdx])"
        case .en:
            return "\(weekdaysEn[weekdayIdx]), \(monthsEn[monthIdx]) \(dayNum)"
        }
    }

    /// Gender-neutral infant age badge derived from `YYYY-MM-DD` birth date.
    public static func formatBabyAge(
        birthDateIso: String,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale = .srLatn
    ) -> String? {
        guard
            let birthDate = DevelopmentalStage.parseIsoCalendarDate(
                birthDateIso.trimmingCharacters(in: .whitespacesAndNewlines),
                in: timeZone
            )
        else {
            return nil
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let birthDay = calendar.startOfDay(for: birthDate)
        let today = calendar.startOfDay(for: now)
        guard let days = calendar.dateComponents([.day], from: birthDay, to: today).day,
            days >= 0
        else {
            return nil
        }

        if days == 0 {
            return locale == .srLatn ? "Danas rođena beba" : "Born today"
        }
        if days < 14 {
            switch locale {
            case .srLatn:
                return formatPlural(count: days, one: "dan", few: "dana", many: "dana")
            case .en:
                return days == 1 ? "1 day" : "\(days) days"
            }
        }
        if days < 60 {
            let weeks = days / 7
            switch locale {
            case .srLatn:
                return formatPlural(count: weeks, one: "nedelja", few: "nedelje", many: "nedelja")
            case .en:
                return weeks == 1 ? "1 week" : "\(weeks) weeks"
            }
        }
        let months = max(2, days / 30)
        switch locale {
        case .srLatn:
            return formatPlural(count: months, one: "mesec", few: "meseca", many: "meseci")
        case .en:
            return months == 1 ? "1 month" : "\(months) months"
        }
    }

    /// Human day-scale label during the first 100 days (`Dan 1 na ovom svetu` .. `Dan 100 na ovom svetu`),
    /// falling back to `formatBabyAge` from day 100 onward. Returns `nil` for invalid or future dates.
    public static func formatWorldDayLabel(
        birthDateIso: String,
        now: Date,
        timeZone: TimeZone,
        locale: AppLocale = .srLatn
    ) -> String? {
        guard
            let birthDate = DevelopmentalStage.parseIsoCalendarDate(
                birthDateIso.trimmingCharacters(in: .whitespacesAndNewlines),
                in: timeZone
            )
        else {
            return nil
        }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let birthDay = calendar.startOfDay(for: birthDate)
        let targetDay = calendar.startOfDay(for: now)
        guard let days = calendar.dateComponents([.day], from: birthDay, to: targetDay).day,
            days >= 0
        else {
            return nil
        }

        if days < 100 {
            let worldDay = days + 1
            return locale == .srLatn
                ? "Dan \(worldDay) na ovom svetu"
                : "Day \(worldDay) in this world"
        }

        return formatBabyAge(birthDateIso: birthDateIso, now: now, timeZone: timeZone, locale: locale)
    }

    /// Non-diagnostic stool appearance labels and neutral factual context.
    public static func formatStoolNote(
        _ note: StoolNote,
        locale: AppLocale = .srLatn
    ) -> (label: String, observationNote: String) {
        switch (note, locale) {
        case (.mustard, .srLatn):
            return ("Senf žuta", "Često zabeležena nijansa kod dojenih beba.")
        case (.mustard, .en):
            return ("Mustard yellow", "Commonly observed hue in breastfed infants.")
        case (.yellowGreen, .srLatn):
            return ("Žuto-zelena", "Prolazna nijansa koja se povremeno javlja u zapisima.")
        case (.yellowGreen, .en):
            return ("Yellow-green", "Temporary shade occasionally noted in logs.")
        case (.seedy, .srLatn):
            return ("Zrnasta", "Uobičajena tekstura u ranim zapisima pelena.")
        case (.seedy, .en):
            return ("Seedy", "Commonly noted texture in early diaper records.")
        case (.brown, .srLatn):
            return ("Smeđa", "Češće viđena kod hranjenja formulom ili uvođenja hrane.")
        case (.brown, .en):
            return ("Brown", "More frequently noted with formula or solid foods.")
        }
    }

    public static func formatSleepTag(_ tag: SleepTag, locale: AppLocale = .srLatn) -> String {
        switch (tag, locale) {
        case (.crib, .srLatn): return "Krevetac"
        case (.contact, .srLatn): return "Naručje"
        case (.stroller, .srLatn): return "Kolica"
        case (.activeTwitchy, .srLatn): return "Aktivan san"
        case (.crib, .en): return "Crib"
        case (.contact, .en): return "Contact"
        case (.stroller, .en): return "Stroller"
        case (.activeTwitchy, .en): return "Active sleep"
        }
    }

    public static func formatObservationTime(
        _ event: BabyEvent,
        now: Date,
        displayTimeZone: TimeZone,
        locale: AppLocale = .srLatn
    ) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = displayTimeZone

        let clock = formatClock24(event.occurredAtUtc, in: displayTimeZone)
        let eventDayStart = calendar.startOfDay(for: event.occurredAtUtc)
        let nowDayStart = calendar.startOfDay(for: now)
        let dayDiff = calendar.dateComponents([.day], from: eventDayStart, to: nowDayStart).day ?? 0

        let eventComps = calendar.dateComponents([.year, .month, .day], from: event.occurredAtUtc)
        let nowComps = calendar.dateComponents([.year], from: now)

        var base: String
        switch locale {
        case .srLatn:
            if dayDiff == 0 {
                base = "danas u \(clock)"
            } else if dayDiff == 1 {
                base = "juče u \(clock)"
            } else if eventComps.year == nowComps.year, let month = eventComps.month, let day = eventComps.day {
                let mName = monthsSr[max(0, min(11, month - 1))]
                base = "\(day). \(mName) u \(clock)"
            } else if let year = eventComps.year, let month = eventComps.month, let day = eventComps.day {
                base = String(format: "%02d.%02d.%04d. u %@", day, month, year, clock)
            } else {
                base = clock
            }

        case .en:
            if dayDiff == 0 {
                base = "today at \(clock)"
            } else if dayDiff == 1 {
                base = "yesterday at \(clock)"
            } else if eventComps.year == nowComps.year, let month = eventComps.month, let day = eventComps.day {
                let mName = monthsEn[max(0, min(11, month - 1))]
                base = "\(mName) \(day) at \(clock)"
            } else if let year = eventComps.year, let month = eventComps.month, let day = eventComps.day {
                base = String(format: "%04d-%02d-%02d at %@", year, month, day, clock)
            } else {
                base = clock
            }
        }

        let displayOffsetAtEvent = displayTimeZone.secondsFromGMT(for: event.occurredAtUtc)
        if event.enteredUtcOffsetSeconds != displayOffsetAtEvent {
            base += " (\(formatUtcOffset(event.enteredUtcOffsetSeconds)))"
        }

        return base
    }

    /// Quiet absolute date/time without "danas"/"juče" shortcuts (e.g. `"23. nov u 16:21"` / `"Nov 23 at 16:21"`).
    public static func formatAbsoluteShortDateTime(
        _ date: Date,
        referenceDate: Date,
        displayTimeZone: TimeZone,
        locale: AppLocale = .srLatn
    ) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = displayTimeZone
        let clock = formatClock24(date, in: displayTimeZone)
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        let refComps = calendar.dateComponents([.year], from: referenceDate)
        guard let year = comps.year, let month = comps.month, let day = comps.day else {
            return clock
        }
        let monthIndex = max(0, min(11, month - 1))
        switch locale {
        case .srLatn:
            if year == refComps.year {
                return "\(day). \(monthsSr[monthIndex]) u \(clock)"
            }
            return String(format: "%02d.%02d.%04d. u %@", day, month, year, clock)
        case .en:
            if year == refComps.year {
                return "\(monthsEn[monthIndex]) \(day) at \(clock)"
            }
            return String(format: "%04d-%02d-%02d at %@", year, month, day, clock)
        }
    }

    public static func formatRelativeFreshness(
        from past: Date,
        to now: Date,
        locale: AppLocale = .srLatn
    ) -> String {
        let diffSec = now.timeIntervalSince(past)
        if diffSec < 0 {
            return locale == .srLatn ? "vreme unapred" : "ahead of device time"
        }

        let diffMinutes = Int((diffSec / 60.0).rounded(.down))
        if diffMinutes < 1 {
            return locale == .srLatn ? "upravo sada" : "just now"
        }

        if diffMinutes < 60 {
            switch locale {
            case .srLatn:
                return "pre \(formatPlural(count: diffMinutes, one: "minut", few: "minuta", many: "minuta"))"
            case .en:
                return "\(diffMinutes) min ago"
            }
        }

        let hours = diffMinutes / 60
        let remMin = diffMinutes % 60
        if hours < 48 {
            switch locale {
            case .srLatn:
                let hPart = formatPlural(count: hours, one: "sat", few: "sata", many: "sati")
                if remMin == 0 {
                    return "pre \(hPart)"
                }
                return "pre \(hPart) i \(remMin) min"
            case .en:
                if remMin == 0 {
                    return "\(hours) hr ago"
                }
                return "\(hours) hr \(remMin) min ago"
            }
        }

        let days = hours / 24
        switch locale {
        case .srLatn:
            return "pre \(formatPlural(count: days, one: "dan", few: "dana", many: "dana"))"
        case .en:
            return days == 1 ? "1 day ago" : "\(days) days ago"
        }
    }

    public static func formatEventSummary(
        _ event: BabyEvent,
        locale: AppLocale = .srLatn,
        volumeUnit: VolumeUnit = .ml
    ) -> String {
        switch event.payload {
        case .feed(let details):
            return formatFeedSummary(details, locale: locale, volumeUnit: volumeUnit)
        case .diaper(let details):
            return formatDiaperSummary(details, locale: locale)
        case .sleep(let details):
            let duration = details.endedAtUtc.timeIntervalSince(event.occurredAtUtc)
            let formattedDuration = formatDuration(seconds: duration, locale: locale)
            let base = locale == .srLatn ? "Spavanje (\(formattedDuration))" : "Sleep (\(formattedDuration))"
            if details.tags.isEmpty {
                return base
            }
            let tagList = details.tags.map { formatSleepTag($0, locale: locale) }.joined(separator: ", ")
            return "\(base) · \(tagList)"
        case .tummyTime(let details):
            return locale == .srLatn
                ? "Vreme na stomaku (\(details.durationMinutes) min)"
                : "Tummy time (\(details.durationMinutes) min)"
        }
    }

    public static func formatFeedRelativeFreshness(
        _ event: BabyEvent,
        anchor: FeedTimestampAnchor,
        now: Date,
        locale: AppLocale = .srLatn
    ) -> String {
        let effectiveDate = anchor.effectiveDate(for: event, now: now)
        return formatRelativeFreshness(from: effectiveDate, to: now, locale: locale)
    }

    public static func formatShiftHandoffText(
        _ snapshot: ShiftHandoffSnapshot,
        displayTimeZone: TimeZone,
        locale: AppLocale = .srLatn,
        optionalNickname: String? = nil,
        volumeUnit: VolumeUnit = .ml,
        feedTimestampAnchor: FeedTimestampAnchor? = nil
    ) -> String {
        let resolvedFeedAnchor = feedTimestampAnchor ?? snapshot.feedTimestampAnchor
        let brand = locale == .srLatn ? "Mali Ritam" : "Little Rhythm"
        let clock = formatClock24(snapshot.generatedAtUtc, in: displayTimeZone)

        let titlePrefix: String
        if locale == .srLatn {
            titlePrefix = "\(brand) · Za smenu (\(clock))"
        } else {
            titlePrefix = "\(brand) · Shift handoff (\(clock))"
        }

        var lines: [String] = []
        if let nick = optionalNickname?.trimmingCharacters(in: .whitespacesAndNewlines), !nick.isEmpty {
            lines.append("\(titlePrefix) · \(nick)")
        } else {
            lines.append(titlePrefix)
        }

        lines.append(
            formatHandoffLine(
                label: locale == .srLatn ? "Hranjenje" : "Feed",
                event: snapshot.lastFeed,
                now: snapshot.generatedAtUtc,
                displayTimeZone: displayTimeZone,
                locale: locale,
                volumeUnit: volumeUnit,
                feedTimestampAnchor: resolvedFeedAnchor
            ))
        lines.append(
            formatHandoffLine(
                label: locale == .srLatn ? "Pelena" : "Diaper",
                event: snapshot.lastDiaper,
                now: snapshot.generatedAtUtc,
                displayTimeZone: displayTimeZone,
                locale: locale,
                volumeUnit: volumeUnit
            ))
        lines.append(
            formatHandoffLine(
                label: locale == .srLatn ? "Spavanje" : "Sleep",
                event: snapshot.lastCompletedSleep,
                now: snapshot.generatedAtUtc,
                displayTimeZone: displayTimeZone,
                locale: locale,
                volumeUnit: volumeUnit
            ))

        if snapshot.isLocalSleepTimerRunning {
            lines.append(
                locale == .srLatn
                    ? "• Spavanje u toku (tajmer aktivan na ovom telefonu)"
                    : "• Sleep in progress (local timer running on this phone)"
            )
        }

        if snapshot.isLocalFeedTimerRunning {
            lines.append(
                locale == .srLatn
                    ? "• Dojenje u toku (tajmer aktivan na ovom telefonu)"
                    : "• Feed in progress (local timer running on this phone)"
            )
        }

        lines.append(
            locale == .srLatn
                ? "Ovo su samo zabeleženi unosi, ne ceo pregled dana."
                : "These are recorded observations only, not a complete daily record."
        )

        return lines.joined(separator: "\n")
    }

    // MARK: - Private Helpers

    private static func formatFeedSummary(
        _ details: FeedDetails,
        locale: AppLocale,
        volumeUnit: VolumeUnit
    ) -> String {
        switch details.method {
        case .breast:
            let base = locale == .srLatn ? "Dojenje" : "Breastfeed"
            var parts: [String] = [base]
            if let side = details.breastSide {
                let sideText: String
                switch (side, locale) {
                case (.left, .srLatn): sideText = "leva"
                case (.right, .srLatn): sideText = "desna"
                case (.both, .srLatn): sideText = "obe"
                case (.left, .en): sideText = "left"
                case (.right, .en): sideText = "right"
                case (.both, .en): sideText = "both"
                }
                parts = ["\(base), \(sideText)"]
            }
            var durationParts: [String] = []
            if let lSec = details.leftDurationSeconds, lSec > 0 {
                let mins = max(1, Int((Double(lSec) / 60.0).rounded()))
                durationParts.append("L \(mins) min")
            }
            if let rSec = details.rightDurationSeconds, rSec > 0 {
                let mins = max(1, Int((Double(rSec) / 60.0).rounded()))
                let prefix = locale == .srLatn ? "D" : "R"
                durationParts.append("\(prefix) \(mins) min")
            }
            if !durationParts.isEmpty {
                parts.append(durationParts.joined(separator: " · "))
            }
            return parts.joined(separator: " · ")

        case .bottle:
            let base = locale == .srLatn ? "Flašica" : "Bottle"
            var suffixes: [String] = []
            if let content = details.bottleContent {
                switch (content, locale) {
                case (.breastMilk, .srLatn): suffixes.append("izdojeno mleko")
                case (.formula, .srLatn): suffixes.append("adaptirana formula")
                case (.breastMilk, .en): suffixes.append("expressed milk")
                case (.formula, .en): suffixes.append("formula")
                }
            }
            if let ml = details.volumeMl {
                suffixes.append(formatVolume(ml: ml, unit: volumeUnit, locale: locale))
            }
            if suffixes.isEmpty { return base }
            return "\(base), \(suffixes.joined(separator: ", "))"

        case nil:
            return locale == .srLatn ? "Hranjenje" : "Feed"
        }
    }

    private static func formatDiaperSummary(_ details: DiaperDetails, locale: AppLocale) -> String {
        let base: String
        switch (details.diaperType, locale) {
        case (.wet, .srLatn): base = "Mokra pelena"
        case (.dirty, .srLatn): base = "Prljava pelena"
        case (.both, .srLatn): base = "Mokra i prljava pelena"
        case (nil, .srLatn): base = "Pelena"
        case (.wet, .en): base = "Wet diaper"
        case (.dirty, .en): base = "Dirty diaper"
        case (.both, .en): base = "Wet & dirty diaper"
        case (nil, .en): base = "Diaper"
        }
        if let stoolNote = details.stoolNote {
            let label = formatStoolNote(stoolNote, locale: locale).label
            return "\(base) · \(label)"
        }
        return base
    }

    private static func formatHandoffLine(
        label: String,
        event: BabyEvent?,
        now: Date,
        displayTimeZone: TimeZone,
        locale: AppLocale,
        volumeUnit: VolumeUnit,
        feedTimestampAnchor: FeedTimestampAnchor = .start
    ) -> String {
        guard let event else {
            let none = locale == .srLatn ? "nema zapisa" : "no record yet"
            return "• \(label): \(none)"
        }
        var anchoredEvent = event
        if event.kind == .feed && feedTimestampAnchor == .end {
            anchoredEvent.occurredAtUtc = feedTimestampAnchor.effectiveDate(for: event, now: now)
        }
        let timeStr = formatObservationTime(anchoredEvent, now: now, displayTimeZone: displayTimeZone, locale: locale)
        let detail = formatEventSummary(event, locale: locale, volumeUnit: volumeUnit)
        return "• \(label): \(timeStr) (\(detail))"
    }

    /// Compact duration without conjunctions (`"< 1 min"`, `"45 min"`, `"5 h"`, `"5 h 10 min"`).
    public static func formatCompactDuration(seconds: TimeInterval) -> String {
        let clamped = max(0, seconds)
        if clamped < 60 { return "< 1 min" }
        let totalMinutes = Int((clamped / 60.0).rounded())
        let (hours, minutes) = (totalMinutes / 60, totalMinutes % 60)
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }

    /// Formats a strictly factual, judgement-free morning bubble line (`ADR-034`, Spec §6.1).
    public static func formatMorningBubble(_ summary: MorningSummary, locale: AppLocale = .srLatn) -> String {
        if let longest = summary.longestSleepSeconds {
            let duration = formatCompactDuration(seconds: longest)
            if summary.wakingsCount > 0 {
                if locale == .srLatn {
                    let w = formatPlural(count: summary.wakingsCount, one: "buđenje", few: "buđenja", many: "buđenja")
                    return "Dobro jutro. Noćas \(w), najduži san \(duration)."
                }
                let w = summary.wakingsCount == 1 ? "1 waking" : "\(summary.wakingsCount) wakings"
                return "Good morning. Last night: \(w), longest sleep \(duration)."
            }
            return locale == .srLatn
                ? "Dobro jutro. Noćas najduži san \(duration)."
                : "Good morning. Last night's longest sleep: \(duration)."
        }
        if locale == .srLatn {
            let feeds = formatPlural(count: summary.nightFeedCount, one: "podoj", few: "podoja", many: "podoja")
            return "Dobro jutro. Noćas \(feeds)."
        }
        let feeds = summary.nightFeedCount == 1 ? "1 feed" : "\(summary.nightFeedCount) feeds"
        return "Good morning. Last night: \(feeds)."
    }
}
