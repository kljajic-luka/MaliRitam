#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
import Foundation
import LittleRhythmCore

/// Two calendar weeks of synthetic nights and evenings for `Ritam -> Ova nedelja` (`FD #32`, `FL-R2`).
/// Compiled only in `Debug` and `BetaSynthetic`, like the seeder itself.
extension UITestScenarioSeeder {
    /// One day: minutes of a sleep that starts at 21:00, feeds from 18:10, diapers from 10:00.
    private struct Day {
        let sleep: Int
        let feeds: Int
        let diapers: Int

        init(_ sleep: Int, _ feeds: Int, _ diapers: Int) {
            self.sleep = sleep
            self.feeds = feeds
            self.diapers = diapers
        }
    }

    /// The week before and this week, Monday first. `nil` when the scenario is not one of the weekly ones.
    /// `-dark` and `-en` may follow any of the three names, also together.
    private static func weeks(for scenario: String) -> [Day]? {
        let quiet = Day(0, 0, 0)
        switch scenario.replacingOccurrences(of: "-dark", with: "").replacingOccurrences(of: "-en", with: "") {
        case "ritam-weeks":
            // Both measures compare: 6 and 5 logged nights and evenings, entries per logged day 3.0 and 3.6.
            let before = [Day(180, 3, 0), Day(175, 1, 0), Day(192, 2, 0), Day(170, 3, 0), quiet, Day(185, 1, 0)]
            let this = [Day(195, 3, 0), Day(216, 4, 0), quiet, Day(181, 3, 0), Day(193, 1, 0), Day(204, 2, 0), quiet]
            return before + [Day(160, 2, 0)] + this
        case "ritam-weeks-edge":
            // The `plus30` fixture of `WeeklyChangeGuardAndWindowTests`: 10 and 13 entries per night, exactly 30%
            // apart, and no evening feeds at all.
            return Array(repeating: Day(180, 0, 9), count: 5) + [quiet, quiet]
                + Array(repeating: Day(240, 0, 12), count: 5) + [quiet, quiet]
        case "ritam-weeks-shifted":
            // Its `independentGuardEvents`: 4 and 7 entries per night (75% apart), 4 and 4 per evening.
            return Array(repeating: Day(180, 0, 3), count: 3) + [Day(180, 3, 0)]
                + Array(repeating: Day(0, 1, 3), count: 3)
                + Array(repeating: Day(240, 0, 7), count: 3) + [Day(240, 3, 0)]
                + Array(repeating: Day(0, 3, 1), count: 3)
        case "ritam-weeks-shifted-evenings":
            // Mirror: 4 and 4 entries per night (sleep compares), 4 and 7 entries per evening (75% apart).
            return Array(repeating: Day(180, 0, 3), count: 3) + [Day(180, 3, 0)]
                + Array(repeating: Day(0, 1, 3), count: 3)
                + Array(repeating: Day(240, 0, 3), count: 3) + [Day(240, 3, 0)]
                + Array(repeating: Day(0, 3, 5), count: 3)
        default:
            return nil
        }
    }

    static func seedWeeks(
        scenario: String, repository: any EventRepository & CareRepository, clock: any Clock
    ) async throws -> SeedOutcome? {
        guard let days = weeks(for: scenario) else { return nil }
        let now = clock.now
        let timeZone = clock.timeZone
        let babyId = BabyProfile.defaultBabyId
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        calendar.firstWeekday = 2
        calendar.minimumDaysInFirstWeek = 4
        let monday =
            calendar.date(from: calendar.dateComponents([.yearForWeekOfYear, .weekOfYear], from: now))
            ?? calendar.startOfDay(for: now)

        var events: [BabyEvent] = []
        func add(_ day: Date, minute: Int, _ payload: (Date) -> EventPayload) {
            let moment = day.addingTimeInterval(Double(minute) * 60)
            guard moment <= now else { return }
            events.append(
                BabyEvent(
                    id: UUID(), babyId: babyId, occurredAtUtc: moment, enteredTimeZoneId: timeZone.identifier,
                    enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: moment), payload: payload(moment),
                    createdAtUtc: moment, updatedAtUtc: moment))
        }
        for (offset, day) in days.enumerated() {
            guard let start = calendar.date(byAdding: .day, value: offset - 7, to: monday) else { continue }
            for index in 0..<day.diapers {
                add(start, minute: 600 + index * 20) { _ in .diaper(DiaperDetails(diaperType: .wet)) }
            }
            for index in 0..<day.feeds {
                add(start, minute: 1090 + index * 50) { _ in .feed(FeedDetails(method: .bottle, volumeMl: 90)) }
            }
            if day.sleep > 0 {
                add(start, minute: 1260) { began in
                    .sleep(SleepDetails(endedAtUtc: began.addingTimeInterval(Double(day.sleep) * 60)))
                }
            }
        }

        let created = now.addingTimeInterval(-42 * 86_400)
        try await repository.replaceAllDataAtomically(
            babies: [BabyProfile(id: babyId, feedingMode: .combo, createdAtUtc: created, updatedAtUtc: created)],
            events: events, careItems: [], careEntries: [],
            preferences: UserPreferences(
                hasCompletedOnboarding: true,
                themePreference: scenario.contains("-dark") ? .night : .day,
                preferredLocale: scenario.contains("-en") ? .en : .srLatn,
                activeBabyId: babyId))
        return SeedOutcome(initialTab: .rhythm, initialUndoBanner: nil)
    }
}
#endif
