import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("BackupReminderEligibility (S5)")
struct BackupReminderEligibilityTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func localDate(year: Int = 2026, month: Int = 11, day: Int = 20, hour: Int, minute: Int = 0) throws -> Date
    {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: comps))
    }

    private func makeNativeEvents(distinctDays: Int, endingOn day: Int = 20) throws -> [BabyEvent] {
        try (0..<distinctDays).map { offset in
            let date = try localDate(day: day - offset, hour: 10)
            return SyntheticFixtures.makeEvent(
                occurredAtUtc: date,
                timeZone: belgrade,
                payload: .diaper(DiaperDetails(diaperType: .wet))
            )
        }
    }

    @Test("Daytime window strictly allows 09:00..<20:00 and blocks night hours (21:00-07:00)")
    func daytimeWindowBoundaries() throws {
        #expect(!BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 3, minute: 17), timeZone: belgrade))
        #expect(!BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 6, minute: 59), timeZone: belgrade))
        #expect(!BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 8, minute: 59), timeZone: belgrade))
        #expect(BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 9, minute: 0), timeZone: belgrade))
        #expect(BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 19, minute: 59), timeZone: belgrade))
        #expect(!BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 20, minute: 0), timeZone: belgrade))
        #expect(!BackupReminderEligibility.isDaytimeWindow(now: try localDate(hour: 21, minute: 0), timeZone: belgrade))
    }

    @Test("Eligibility enforces minimum active days and active-timer suppression")
    func activeDayAndTimerGates() throws {
        let noon = try localDate(hour: 12)
        #expect(
            BackupReminderEligibility.isEligible(
                BackupReminderInput(
                    activeLoggedDays: 14, now: noon, timeZone: belgrade, hasActiveTimers: false,
                    lastBackupExportedAtUtc: nil, backupReminderDismissedAtUtc: nil
                )
            )
        )
        #expect(
            !BackupReminderEligibility.isEligible(
                BackupReminderInput(
                    activeLoggedDays: 13, now: noon, timeZone: belgrade, hasActiveTimers: false,
                    lastBackupExportedAtUtc: nil, backupReminderDismissedAtUtc: nil
                )
            )
        )
        #expect(
            !BackupReminderEligibility.isEligible(
                BackupReminderInput(
                    activeLoggedDays: 20, now: noon, timeZone: belgrade, hasActiveTimers: true,
                    lastBackupExportedAtUtc: nil, backupReminderDismissedAtUtc: nil
                )
            )
        )
    }

    @Test("Eligibility enforces 30-day backup export and dismissal cadences safely under clock skew")
    func backupAndDismissalCadenceGates() throws {
        let noon = try localDate(hour: 12)
        let twentyNineDaysAgo = noon.addingTimeInterval(-29 * 86_400)
        let thirtyDaysAgo = noon.addingTimeInterval(-30 * 86_400)
        let futureClockSkew = noon.addingTimeInterval(3_600)

        let backupCases: [(Date?, Bool)] = [
            (twentyNineDaysAgo, false),
            (thirtyDaysAgo, true),
            (futureClockSkew, false),
        ]
        for (exportedAt, expected) in backupCases {
            #expect(
                BackupReminderEligibility.isEligible(
                    BackupReminderInput(
                        activeLoggedDays: 20, now: noon, timeZone: belgrade, hasActiveTimers: false,
                        lastBackupExportedAtUtc: exportedAt, backupReminderDismissedAtUtc: nil
                    )
                ) == expected
            )
        }
        for (dismissedAt, expected) in backupCases {
            #expect(
                BackupReminderEligibility.isEligible(
                    BackupReminderInput(
                        activeLoggedDays: 20, now: noon, timeZone: belgrade, hasActiveTimers: false,
                        lastBackupExportedAtUtc: nil, backupReminderDismissedAtUtc: dismissedAt
                    )
                ) == expected
            )
        }
    }

    @Test("Event-based eligibility counts only native non-deleted days")
    func eventBasedEligibilityExcludesImportsAndDeleted() throws {
        let noon = try localDate(hour: 12)
        let prefs = UserPreferences()
        let importedEvents = try (0..<20).map { offset in
            let date = try localDate(day: 20 - offset, hour: 11)
            return BabyEvent(
                occurredAtUtc: date,
                enteredTimeZoneId: belgrade.identifier,
                enteredUtcOffsetSeconds: belgrade.secondsFromGMT(for: date),
                payload: .diaper(DiaperDetails(diaperType: .wet)),
                createdAtUtc: date,
                updatedAtUtc: date,
                legacySourceId: "nara-\(offset)"
            )
        }
        #expect(
            !BackupReminderEligibility.isEligible(
                events: importedEvents, preferences: prefs, hasActiveTimers: false, now: noon, timeZone: belgrade
            )
        )

        var nativeFourteen = try makeNativeEvents(distinctDays: 14)
        #expect(
            BackupReminderEligibility.isEligible(
                events: nativeFourteen, preferences: prefs, hasActiveTimers: false, now: noon, timeZone: belgrade
            )
        )

        nativeFourteen[0].deletedAtUtc = noon
        #expect(
            !BackupReminderEligibility.isEligible(
                events: nativeFourteen, preferences: prefs, hasActiveTimers: false, now: noon, timeZone: belgrade
            )
        )
    }

    @Test("UserPreferences decodes legacy JSON without backupReminderDismissedAtUtc and round-trips when set")
    func preferencesBackwardCompatibility() throws {
        let legacyJSON = Data(#"{"hasCompletedOnboarding":true,"preferredLocale":"sr-Latn"}"#.utf8)
        let decodedLegacy = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decodedLegacy.backupReminderDismissedAtUtc == nil)

        let timestamp = try localDate(hour: 14, minute: 30)
        let prefs = UserPreferences(backupReminderDismissedAtUtc: timestamp)
        let encoded = try JSONEncoder().encode(prefs)
        let roundTripped = try JSONDecoder().decode(UserPreferences.self, from: encoded)
        #expect(roundTripped.backupReminderDismissedAtUtc == timestamp)
    }
}
