import Foundation

/// Pure input snapshot for `BackupReminderEligibility.isEligible(_:)`.
public struct BackupReminderInput: Equatable, Sendable {
    public let activeLoggedDays: Int
    public let now: Date
    public let timeZone: TimeZone
    public let hasActiveTimers: Bool
    public let lastBackupExportedAtUtc: Date?
    public let backupReminderDismissedAtUtc: Date?

    public init(
        activeLoggedDays: Int,
        now: Date,
        timeZone: TimeZone,
        hasActiveTimers: Bool,
        lastBackupExportedAtUtc: Date?,
        backupReminderDismissedAtUtc: Date?
    ) {
        self.activeLoggedDays = activeLoggedDays
        self.now = now
        self.timeZone = timeZone
        self.hasActiveTimers = hasActiveTimers
        self.lastBackupExportedAtUtc = lastBackupExportedAtUtc
        self.backupReminderDismissedAtUtc = backupReminderDismissedAtUtc
    }
}

/// Pure daytime-only, non-guilt eligibility rules for the calm below-the-fold encrypted backup reminder (`ADR-032`).
/// Strictly silent during night hours (never shown 20:00–08:59 local time, covering 21:00–07:00 Night Calm)
/// and whenever any feed or sleep timer is running.
public enum BackupReminderEligibility {
    public static let minimumActiveDays: Int = 14
    public static let daytimeStartHour: Int = 9
    public static let daytimeEndHourExclusive: Int = 20
    public static let repeatIntervalDays: Int = 30
    public static let repeatIntervalSeconds: TimeInterval = Double(repeatIntervalDays) * 86_400

    /// Returns `true` strictly for local hours `09:00..<20:00` (hard silence `20:00–08:59`).
    public static func isDaytimeWindow(now: Date, timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: now)
        return hour >= daytimeStartHour && hour < daytimeEndHourExclusive
    }

    public static func isEligible(_ input: BackupReminderInput) -> Bool {
        guard !input.hasActiveTimers,
            input.activeLoggedDays >= minimumActiveDays,
            isDaytimeWindow(now: input.now, timeZone: input.timeZone)
        else {
            return false
        }
        if let lastBackup = input.lastBackupExportedAtUtc,
            input.now.timeIntervalSince(lastBackup) < repeatIntervalSeconds
        {
            return false
        }
        if let dismissedAt = input.backupReminderDismissedAtUtc,
            input.now.timeIntervalSince(dismissedAt) < repeatIntervalSeconds
        {
            return false
        }
        return true
    }

    public static func isEligible(
        events: [BabyEvent],
        preferences: UserPreferences,
        hasActiveTimers: Bool,
        now: Date,
        timeZone: TimeZone
    ) -> Bool {
        let activeDays = FeedbackPromptEligibility.countActiveLoggedDays(events: events, timeZone: timeZone)
        return isEligible(
            BackupReminderInput(
                activeLoggedDays: activeDays,
                now: now,
                timeZone: timeZone,
                hasActiveTimers: hasActiveTimers,
                lastBackupExportedAtUtc: preferences.lastBackupExportedAtUtc,
                backupReminderDismissedAtUtc: preferences.backupReminderDismissedAtUtc
            )
        )
    }
}
