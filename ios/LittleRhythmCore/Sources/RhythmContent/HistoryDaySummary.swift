import Foundation
import RhythmDomain

/// Pure, observational daily totals for Zapisi sticky day headers (Layer 1 facts only —
/// zero targets, scores, or assessments; private `careCount` stays strictly local).
public struct HistoryDayFacts: Equatable, Sendable {
    public let feedCount: Int
    public let diaperCount: Int
    public let sleepSeconds: Int
    public let tummyTimeMinutes: Int
    public let careCount: Int

    public init(
        feedCount: Int = 0,
        diaperCount: Int = 0,
        sleepSeconds: Int = 0,
        tummyTimeMinutes: Int = 0,
        careCount: Int = 0
    ) {
        self.feedCount = max(0, feedCount)
        self.diaperCount = max(0, diaperCount)
        self.sleepSeconds = max(0, sleepSeconds)
        self.tummyTimeMinutes = max(0, tummyTimeMinutes)
        self.careCount = max(0, careCount)
    }

    public var isEmpty: Bool {
        feedCount == 0 && diaperCount == 0 && sleepSeconds == 0 && tummyTimeMinutes == 0 && careCount == 0
    }

    public static func compute(events: [BabyEvent], careEntries: [CareEntry]) -> HistoryDayFacts {
        var feeds = 0
        var diapers = 0
        var sleepSpans: [(start: Date, end: Date)] = []
        var tummyMin = 0

        for event in events where !event.isDeleted {
            switch event.payload {
            case .feed:
                feeds += 1
            case .diaper:
                diapers += 1
            case .sleep(let details):
                sleepSpans.append((start: event.occurredAtUtc, end: details.endedAtUtc))
            case .tummyTime(let details):
                tummyMin += max(0, details.durationMinutes)
            }
        }

        let sleepSec = Int(SleepIntervals.totalSeconds(SleepIntervals.merge(sleepSpans)).rounded())
        let care = careEntries.reduce(into: 0) { count, entry in
            if !entry.isDeleted { count += 1 }
        }

        return HistoryDayFacts(
            feedCount: feeds,
            diaperCount: diapers,
            sleepSeconds: sleepSec,
            tummyTimeMinutes: tummyMin,
            careCount: care
        )
    }

    /// Formats strictly recorded observations for a day header, omitting any zero category.
    /// Returns `nil` when nothing was recorded on that day.
    public func formattedSummary(locale: AppLocale) -> String? {
        var parts: [String] = []

        if feedCount > 0 {
            let text =
                locale == .srLatn
                ? SerbianFormatter.formatPlural(count: feedCount, one: "hranjenje", few: "hranjenja", many: "hranjenja")
                : (feedCount == 1 ? "1 feed" : "\(feedCount) feeds")
            parts.append(text)
        }

        if diaperCount > 0 {
            let text =
                locale == .srLatn
                ? SerbianFormatter.formatPlural(count: diaperCount, one: "pelena", few: "pelene", many: "pelena")
                : (diaperCount == 1 ? "1 diaper" : "\(diaperCount) diapers")
            parts.append(text)
        }

        if sleepSeconds > 0 {
            let duration = Self.formatCompactDuration(seconds: sleepSeconds)
            let suffix = locale == .srLatn ? "sna" : "sleep"
            parts.append("\(duration) \(suffix)")
        }

        if tummyTimeMinutes > 0 {
            let suffix = locale == .srLatn ? "na stomaku" : "tummy"
            parts.append("\(tummyTimeMinutes) min \(suffix)")
        }

        if careCount > 0 {
            let text =
                locale == .srLatn
                ? SerbianFormatter.formatPlural(
                    count: careCount, one: "unos nege", few: "unosa nege", many: "unosa nege"
                )
                : (careCount == 1 ? "1 care note" : "\(careCount) care notes")
            parts.append(text)
        }

        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static func formatCompactDuration(seconds: Int) -> String {
        if seconds < 60 { return "< 1 min" }
        let totalMinutes = (seconds + 30) / 60
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours == 0 { return "\(minutes) min" }
        return minutes == 0 ? "\(hours) h" : "\(hours) h \(minutes) min"
    }
}

/// Expands logged Zapisi day keys so recent gap days appear explicitly with one quiet "—" row
/// (sparse-day honesty) without inventing empty days prior to the user's earliest log.
public enum HistoryDayGapBuilder {
    public static func expandDayKeys(
        loggedDateKeys: [String],
        now: Date,
        timeZone: TimeZone,
        maxWindowDays: Int = 7
    ) -> [String] {
        guard !loggedDateKeys.isEmpty else { return [] }

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        let todayStart = calendar.startOfDay(for: now)
        let parsedDates = loggedDateKeys.compactMap {
            DevelopmentalStage.parseIsoCalendarDate($0, in: timeZone).map { calendar.startOfDay(for: $0) }
        }

        var result = Set(loggedDateKeys)

        if let earliestLogged = parsedDates.min() {
            let spanDays = max(0, calendar.dateComponents([.day], from: earliestLogged, to: todayStart).day ?? 0)
            let windowSteps = min(spanDays, max(0, maxWindowDays - 1))
            for offset in 0...windowSteps {
                if let date = calendar.date(byAdding: .day, value: -offset, to: todayStart) {
                    result.insert(isoDayKey(for: date, calendar: calendar))
                }
            }
        }

        return result.sorted(by: >)
    }

    /// The day an entry reaches into. A sleep over midnight belongs to the next day too; one until 00:00 does not.
    public static func lastDayKey(of event: BabyEvent, calendar: Calendar) -> String {
        var last = event.occurredAtUtc
        if case .sleep(let details) = event.payload { last = max(last, details.endedAtUtc.addingTimeInterval(-1)) }
        return isoDayKey(for: last, calendar: calendar)
    }

    public static func isoDayKey(for date: Date, calendar: Calendar) -> String {
        let comps = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", comps.year ?? 1970, comps.month ?? 1, comps.day ?? 1)
    }
}

/// Neutral, bilingual age-range tag metadata for `Nauka` article index rows without altering
/// peer-reviewed article copy in `ScienceCatalog`.
public enum ScienceArticleAgeTag {
    public static func label(for articleId: ScienceArticleID, locale: AppLocale) -> String {
        switch articleId {
        case .blumberg:
            return locale == .srLatn ? "0–3 mes." : "0–3 mo"
        case .fenton:
            return locale == .srLatn ? "0–4 mes." : "0–4 mo"
        case .spencer:
            return locale == .srLatn ? "0–6 mes." : "0–6 mo"
        case .lampl, .safeSleep:
            return locale == .srLatn ? "0–12 mes." : "0–12 mo"
        }
    }
}
