import Foundation

/// A quiet first-export reminder for a caregiver who already has records to keep.
public enum BackupReminderEligibility {
    public static func isEligible(
        now: Date,
        timeZone: TimeZone,
        hasRecords: Bool,
        lastBackupExportedAtUtc: Date?,
        isDismissed: Bool
    ) -> Bool {
        hasRecords && lastBackupExportedAtUtc == nil && !isDismissed
            && !MotionResolver.isNightCalm(date: now, timeZone: timeZone)
    }
}
