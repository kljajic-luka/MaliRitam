import Foundation

/// Coarse privacy-preserving bucket of distinct active logged calendar days.
public enum ActiveDaysBucket: String, Equatable, Codable, CaseIterable, Sendable {
    case under3 = "<3d"
    case days3To6 = "3-6d"
    case days7To13 = "7-13d"
    case days14Plus = "14d+"

    public static func from(activeLoggedDays: Int) -> ActiveDaysBucket {
        switch activeLoggedDays {
        case ..<3:
            return .under3
        case 3...6:
            return .days3To6
        case 7...13:
            return .days7To13
        default:
            return .days14Plus
        }
    }
}

/// Four one-tap feedback topics requiring zero typing.
public enum FeedbackTopic: String, CaseIterable, Identifiable, Equatable, Codable, Sendable {
    case confusing
    case idea
    case bug
    case calmAndClear = "calm_and_clear"

    public var id: String { rawValue }
}

/// Pure daytime-only, one-time eligibility rules for the gentle below-the-fold Home feedback card.
/// Hard nighttime silence is enforced strictly between 20:00 and 08:59 local time.
public enum FeedbackPromptEligibility {
    public static let minimumActiveDays: Int = 3
    public static let daytimeStartHour: Int = 9
    public static let daytimeEndHourExclusive: Int = 20

    /// Returns `true` strictly for local hours `09:00..<20:00` (hard silence `20:00–08:59`).
    public static func isDaytimeWindow(now: Date, timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: now)
        return hour >= daytimeStartHour && hour < daytimeEndHourExclusive
    }

    /// Counts distinct local calendar days with at least one non-deleted natively logged observation event.
    /// Intentionally excludes private `Dnevna nega` care entries and imported CSV/legacy history (`legacySourceId != nil`).
    public static func countActiveLoggedDays(events: [BabyEvent], timeZone: TimeZone) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        var distinctDays: Set<String> = []
        for event in events where !event.isDeleted && event.legacySourceId == nil {
            let comps = calendar.dateComponents([.year, .month, .day], from: event.occurredAtUtc)
            if let year = comps.year, let month = comps.month, let day = comps.day {
                distinctDays.insert("\(year)-\(month)-\(day)")
            }
        }
        return distinctDays.count
    }

    /// Enforces all 3 gates: not dismissed/opened before, `>= 3` active days, and `09:00..<20:00` local time.
    public static func isEligible(
        activeLoggedDays: Int,
        now: Date,
        timeZone: TimeZone,
        hasDismissedOrOpened: Bool
    ) -> Bool {
        guard !hasDismissedOrOpened else { return false }
        guard activeLoggedDays >= minimumActiveDays else { return false }
        return isDaytimeWindow(now: now, timeZone: timeZone)
    }

    public static func isEligible(
        events: [BabyEvent],
        preferences: UserPreferences,
        now: Date,
        timeZone: TimeZone
    ) -> Bool {
        guard !preferences.hasDismissedHomeFeedbackPrompt,
            isDaytimeWindow(now: now, timeZone: timeZone)
        else {
            return false
        }
        let activeDays = countActiveLoggedDays(events: events, timeZone: timeZone)
        return activeDays >= minimumActiveDays
    }
}
