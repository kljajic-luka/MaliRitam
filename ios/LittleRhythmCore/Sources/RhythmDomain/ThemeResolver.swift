import Foundation

/// Temporary Day/Night override triggered by Home's header moon/sun toggle (`ADR-034`, Spec §6.1).
/// Persisted in `UserPreferences` (zero SQLite DDL) and expires at the next `21:00` or `07:00` local boundary.
public struct QuickThemeOverride: Equatable, Codable, Sendable {
    public let theme: ResolvedTheme
    public let expiresAtUtc: Date

    public init(theme: ResolvedTheme, expiresAtUtc: Date) {
        self.theme = theme
        self.expiresAtUtc = expiresAtUtc
    }

    public func isActive(at now: Date) -> Bool { now < expiresAtUtc }
}

/// Resolves Day (`Jutarnji lan`) vs Night (`Noćni mir`), honoring header overrides, preferences, system, and clock.
public enum ThemeResolver {
    public static let quickOverrideNightStartHour = 21
    public static let quickOverrideDayStartHour = 7

    /// True between 21:00 and 06:29 inclusive in the given timezone.
    public static func isNurseryNightHour(_ date: Date, in timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour = components.hour ?? 12
        let minute = components.minute ?? 0
        return hour >= 21 || hour < 6 || (hour == 6 && minute < 30)
    }

    /// Returns the next local `07:00` or `21:00` automatic switch instant strictly after `now`.
    public static func nextAutoSwitchDate(after now: Date, in timeZone: TimeZone) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: now)
        let todayStart = calendar.startOfDay(for: now)
        let targetDay: Date
        let targetHour: Int
        if hour < quickOverrideDayStartHour {
            (targetDay, targetHour) = (todayStart, quickOverrideDayStartHour)
        } else if hour < quickOverrideNightStartHour {
            (targetDay, targetHour) = (todayStart, quickOverrideNightStartHour)
        } else {
            let tomorrow =
                calendar.date(byAdding: .day, value: 1, to: todayStart) ?? todayStart.addingTimeInterval(86_400)
            (targetDay, targetHour) = (tomorrow, quickOverrideDayStartHour)
        }
        return calendar.date(bySettingHour: targetHour, minute: 0, second: 0, of: targetDay)
            ?? now.addingTimeInterval(10 * 3_600)
    }

    public static func resolve(
        preference: ThemePreference, autoNightHoursEnabled: Bool, systemIsDark: Bool,
        now: Date, timeZone: TimeZone, hasCompletedOnboarding: Bool = true,
        quickOverride: QuickThemeOverride? = nil
    ) -> ResolvedTheme {
        if let quickOverride, quickOverride.isActive(at: now) { return quickOverride.theme }
        switch preference {
        case .day: return .day
        case .night: return .night
        case .system:
            if systemIsDark { return .night }
            if !hasCompletedOnboarding && CircadianWelcomeResolver.isLateNightOnboardingWindow(now, in: timeZone) {
                return .night
            }
            if autoNightHoursEnabled && isNurseryNightHour(now, in: timeZone) { return .night }
            return .day
        }
    }

    /// Computes the next `QuickThemeOverride` for the header toggle; returns `nil` when restoring base resolution.
    public static func toggledOverride(
        preferences: UserPreferences, systemIsDark: Bool, now: Date, timeZone: TimeZone
    ) -> QuickThemeOverride? {
        let current = resolve(
            preference: preferences.themePreference, autoNightHoursEnabled: preferences.autoNightHoursEnabled,
            systemIsDark: systemIsDark, now: now, timeZone: timeZone,
            hasCompletedOnboarding: preferences.hasCompletedOnboarding, quickOverride: preferences.quickThemeOverride
        )
        let target: ResolvedTheme = (current == .night) ? .day : .night
        let base = resolve(
            preference: preferences.themePreference, autoNightHoursEnabled: preferences.autoNightHoursEnabled,
            systemIsDark: systemIsDark, now: now, timeZone: timeZone,
            hasCompletedOnboarding: preferences.hasCompletedOnboarding, quickOverride: nil
        )
        if target == base { return nil }
        return QuickThemeOverride(theme: target, expiresAtUtc: nextAutoSwitchDate(after: now, in: timeZone))
    }
}
