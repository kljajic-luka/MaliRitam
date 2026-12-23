import Foundation

/// Persisted weekly-card visibility state stored inside `UserPreferences` JSON (zero SQLite DDL).
public struct WeeklyChangeCardState: Equatable, Codable, Sendable {
    public var lastShownWeekKey: String?
    public var lastDismissedWeekKey: String?

    public init(lastShownWeekKey: String? = nil, lastDismissedWeekKey: String? = nil) {
        self.lastShownWeekKey = lastShownWeekKey
        self.lastDismissedWeekKey = lastDismissedWeekKey
    }

    private enum CodingKeys: String, CodingKey {
        case lastShownWeekKey
        case lastDismissedWeekKey
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.lastShownWeekKey = try container.decodeIfPresent(String.self, forKey: .lastShownWeekKey)
        self.lastDismissedWeekKey = try container.decodeIfPresent(String.self, forKey: .lastDismissedWeekKey)
    }
}

/// One completed sleep stretch falling inside a night window (`18:00..<02:00` local start).
public struct WeeklyChangeSleepStretch: Identifiable, Equatable, Sendable {
    public let id: String
    public let startedAtUtc: Date
    public let endedAtUtc: Date
    public let durationSeconds: TimeInterval
    public let durationMinutes: Int
    public let startedBeforeMidnight: Bool
    public let startMinuteOfDay: Double
    public let endMinuteOfDay: Double
    public let wrapsMidnight: Bool

    public init(
        id: String,
        startedAtUtc: Date,
        endedAtUtc: Date,
        durationSeconds: TimeInterval,
        durationMinutes: Int,
        startedBeforeMidnight: Bool,
        startMinuteOfDay: Double,
        endMinuteOfDay: Double,
        wrapsMidnight: Bool
    ) {
        self.id = id
        self.startedAtUtc = startedAtUtc
        self.endedAtUtc = endedAtUtc
        self.durationSeconds = durationSeconds
        self.durationMinutes = durationMinutes
        self.startedBeforeMidnight = startedBeforeMidnight
        self.startMinuteOfDay = startMinuteOfDay
        self.endMinuteOfDay = endMinuteOfDay
        self.wrapsMidnight = wrapsMidnight
    }
}

/// One night slot in a 7-day calendar week (`qualifies` when at least one night sleep was logged).
public struct WeeklyChangeNightRecord: Identifiable, Equatable, Sendable {
    public var id: String { dateKey }
    public let dateKey: String
    public let date: Date
    public let longestStretch: WeeklyChangeSleepStretch?
    public let allSleeps: [WeeklyChangeSleepStretch]
    public let sleepEntryCount: Int
    public let totalDayEventsCount: Int

    public var qualifies: Bool { sleepEntryCount > 0 }

    public init(
        dateKey: String,
        date: Date,
        longestStretch: WeeklyChangeSleepStretch?,
        allSleeps: [WeeklyChangeSleepStretch],
        sleepEntryCount: Int,
        totalDayEventsCount: Int
    ) {
        self.dateKey = dateKey
        self.date = date
        self.longestStretch = longestStretch
        self.allSleeps = allSleeps
        self.sleepEntryCount = sleepEntryCount
        self.totalDayEventsCount = totalDayEventsCount
    }
}

/// One evening slot (`18:00..<22:00`) in a 7-day calendar week.
public struct WeeklyChangeEveningRecord: Identifiable, Equatable, Sendable {
    public var id: String { dateKey }
    public let dateKey: String
    public let date: Date
    public let feedMinutesOfDay: [Double]
    public let feedCount: Int
    public let totalDayEventsCount: Int

    public var qualifies: Bool { feedCount > 0 }
    public var hasCluster: Bool { feedCount >= 3 }

    public init(
        dateKey: String,
        date: Date,
        feedMinutesOfDay: [Double],
        feedCount: Int,
        totalDayEventsCount: Int
    ) {
        self.dateKey = dateKey
        self.date = date
        self.feedMinutesOfDay = feedMinutesOfDay
        self.feedCount = feedCount
        self.totalDayEventsCount = totalDayEventsCount
    }
}

/// Complete Monday–Sunday local calendar week containing 7 night records and 7 evening records.
/// `nightsSoFar` and `eveningsSoFar` are `7` for a finished week and count only the nights or evenings
/// that have passed or already qualify in the running week.
public struct WeeklyChangeWeekRange: Equatable, Sendable {
    public let weekKey: String
    public let startDate: Date
    public let endDate: Date
    public let nights: [WeeklyChangeNightRecord]
    public let evenings: [WeeklyChangeEveningRecord]
    public let nightsSoFar: Int
    public let eveningsSoFar: Int

    public init(
        weekKey: String,
        startDate: Date,
        endDate: Date,
        nights: [WeeklyChangeNightRecord],
        evenings: [WeeklyChangeEveningRecord],
        nightsSoFar: Int? = nil,
        eveningsSoFar: Int? = nil
    ) {
        self.weekKey = weekKey
        self.startDate = startDate
        self.endDate = endDate
        self.nights = nights
        self.evenings = evenings
        self.nightsSoFar = nightsSoFar ?? nights.count
        self.eveningsSoFar = eveningsSoFar ?? evenings.count
    }

    /// Counts nights (`18:00..<02:00`) and evenings (`18:00..<22:00`) passed or already logged so far; finished weeks
    /// stay at `7`.
    static func countSoFar(
        nights: [WeeklyChangeNightRecord], evenings: [WeeklyChangeEveningRecord],
        endDate: Date, now: Date, calendar: Calendar
    ) -> (Int, Int) {
        guard now < endDate else { return (nights.count, evenings.count) }
        let todayStart = calendar.startOfDay(for: now)
        let nowHour = calendar.component(.hour, from: now)
        let nightsCount = nights.filter { night in
            if night.qualifies { return true }
            let nextDay = calendar.date(byAdding: .day, value: 1, to: night.date) ?? night.date
            let nextIsToday = calendar.isDate(nextDay, inSameDayAs: todayStart)
            return (!nextIsToday && nextDay < todayStart) || (nextIsToday && nowHour >= 2)
        }.count
        let eveningsCount = evenings.filter { evening in
            if evening.qualifies { return true }
            let isToday = calendar.isDate(evening.date, inSameDayAs: todayStart)
            return (!isToday && evening.date < todayStart) || (isToday && nowHour >= 22)
        }.count
        return (nightsCount, eveningsCount)
    }
}

/// Neutral suppression cause exposed for the `Ritam -> Ova nedelja` `"Zašto?"` disclosure.
public enum WeeklyChangeSuppressionReason: String, Equatable, Sendable {
    case insufficientNights
    case insufficientEvenings
    case loggingRateShifted
}

/// Aggregated night-sleep comparison denominators and guard diagnostics across two weeks.
public struct WeeklyChangeSleepSummary: Equatable, Sendable {
    public let currentQualifyingNights: Int
    public let previousQualifyingNights: Int
    public let currentBeforeMidnightCount: Int
    public let previousBeforeMidnightCount: Int
    public let currentLongestMinutes: Int?
    public let previousLongestMinutes: Int?
    public let currentEntriesPerQualifyingDay: Double
    public let previousEntriesPerQualifyingDay: Double
    public let suppressionReason: WeeklyChangeSuppressionReason?

    public init(
        currentQualifyingNights: Int,
        previousQualifyingNights: Int,
        currentBeforeMidnightCount: Int,
        previousBeforeMidnightCount: Int,
        currentLongestMinutes: Int?,
        previousLongestMinutes: Int?,
        currentEntriesPerQualifyingDay: Double,
        previousEntriesPerQualifyingDay: Double,
        suppressionReason: WeeklyChangeSuppressionReason?
    ) {
        self.currentQualifyingNights = currentQualifyingNights
        self.previousQualifyingNights = previousQualifyingNights
        self.currentBeforeMidnightCount = currentBeforeMidnightCount
        self.previousBeforeMidnightCount = previousBeforeMidnightCount
        self.currentLongestMinutes = currentLongestMinutes
        self.previousLongestMinutes = previousLongestMinutes
        self.currentEntriesPerQualifyingDay = currentEntriesPerQualifyingDay
        self.previousEntriesPerQualifyingDay = previousEntriesPerQualifyingDay
        self.suppressionReason = suppressionReason
    }
}

/// Aggregated evening feed-cluster denominators and guard diagnostics across two weeks.
public struct WeeklyChangeEveningSummary: Equatable, Sendable {
    public let currentQualifyingEvenings: Int
    public let previousQualifyingEvenings: Int
    public let currentClusterEvenings: Int
    public let previousClusterEvenings: Int
    public let currentEntriesPerQualifyingDay: Double
    public let previousEntriesPerQualifyingDay: Double
    public let suppressionReason: WeeklyChangeSuppressionReason?

    public init(
        currentQualifyingEvenings: Int,
        previousQualifyingEvenings: Int,
        currentClusterEvenings: Int,
        previousClusterEvenings: Int,
        currentEntriesPerQualifyingDay: Double,
        previousEntriesPerQualifyingDay: Double,
        suppressionReason: WeeklyChangeSuppressionReason?
    ) {
        self.currentQualifyingEvenings = currentQualifyingEvenings
        self.previousQualifyingEvenings = previousQualifyingEvenings
        self.currentClusterEvenings = currentClusterEvenings
        self.previousClusterEvenings = previousClusterEvenings
        self.currentEntriesPerQualifyingDay = currentEntriesPerQualifyingDay
        self.previousEntriesPerQualifyingDay = previousEntriesPerQualifyingDay
        self.suppressionReason = suppressionReason
    }
}

/// Strictly neutral observation types (longest recorded sleep and evening feed cluster only, FD #27 D21/D23).
public enum WeeklyChangeObservation: Equatable, Sendable {
    case longestSleepBeforeMidnight(currentCount: Int, currentTotal: Int, previousCount: Int, previousTotal: Int)
    case longestSleepLength(
        currentMinutes: Int, previousMinutes: Int, currentQualifyingNights: Int, previousQualifyingNights: Int
    )
    case eveningFeedCluster(currentCount: Int, currentTotal: Int, previousCount: Int, previousTotal: Int)
}

/// Full pure weekly comparison report returned by `WeeklyChangeEvaluator.evaluate(...)`.
public struct WeeklyChangeReport: Equatable, Sendable {
    public let currentWeek: WeeklyChangeWeekRange
    public let previousWeek: WeeklyChangeWeekRange
    public let sleepSummary: WeeklyChangeSleepSummary
    public let eveningSummary: WeeklyChangeEveningSummary
    public let observations: [WeeklyChangeObservation]

    public init(
        currentWeek: WeeklyChangeWeekRange,
        previousWeek: WeeklyChangeWeekRange,
        sleepSummary: WeeklyChangeSleepSummary,
        eveningSummary: WeeklyChangeEveningSummary,
        observations: [WeeklyChangeObservation]
    ) {
        self.currentWeek = currentWeek
        self.previousWeek = previousWeek
        self.sleepSummary = sleepSummary
        self.eveningSummary = eveningSummary
        self.observations = observations
    }
}
