import Foundation
import LittleRhythmCore
import Testing

struct BackupReminderEligibilityTests {
    @Test func usesLocalDaytime() throws {
        let timeZone = try #require(TimeZone(identifier: "Europe/Belgrade"))
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone

        func eligible(at hour: Int, minute: Int = 0) throws -> Bool {
            let now = try #require(
                calendar.date(from: DateComponents(year: 2026, month: 7, day: 1, hour: hour, minute: minute))
            )
            return BackupReminderEligibility.isEligible(
                now: now, timeZone: timeZone, hasRecords: true, lastBackupExportedAtUtc: nil, isDismissed: false
            )
        }

        try #expect(!eligible(at: 6, minute: 59))
        try #expect(eligible(at: 7))
        try #expect(eligible(at: 20, minute: 59))
        try #expect(!eligible(at: 21))
        try #expect(!eligible(at: 0))
    }

    @Test func suppressesReminderWhenThereIsNothingToBackUpOrTheCaregiverHasDismissedIt() {
        #expect(isEligible())
        #expect(!isEligible(hasRecords: false))
        #expect(!isEligible(lastBackupExportedAtUtc: Date(timeIntervalSince1970: 0)))
        #expect(!isEligible(isDismissed: true))
    }

    private func isEligible(
        hasRecords: Bool = true,
        lastBackupExportedAtUtc: Date? = nil, isDismissed: Bool = false
    ) -> Bool {
        let midday = Date(timeIntervalSince1970: 12 * 60 * 60)
        return BackupReminderEligibility.isEligible(
            now: midday, timeZone: .gmt, hasRecords: hasRecords,
            lastBackupExportedAtUtc: lastBackupExportedAtUtc, isDismissed: isDismissed
        )
    }
}
