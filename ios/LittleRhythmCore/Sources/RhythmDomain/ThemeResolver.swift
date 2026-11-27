import Foundation

/// Resolves whether the UI renders the warm day palette (`Jutarnji lan`) or
/// True OLED Amber night palette (`Noćni mir`).
public enum ThemeResolver {
    /// True between 21:00 and 06:29 inclusive in the given timezone.
    public static func isNurseryNightHour(_ date: Date, in timeZone: TimeZone) -> Bool {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let components = calendar.dateComponents([.hour, .minute], from: date)
        let hour = components.hour ?? 12
        let minute = components.minute ?? 0
        return hour >= 21 || hour < 6 || (hour == 6 && minute < 30)
    }

    public static func resolve(
        preference: ThemePreference,
        autoNightHoursEnabled: Bool,
        systemIsDark: Bool,
        now: Date,
        timeZone: TimeZone,
        hasCompletedOnboarding: Bool = true
    ) -> ResolvedTheme {
        switch preference {
        case .day:
            return .day
        case .night:
            return .night
        case .system:
            if systemIsDark {
                return .night
            }
            if !hasCompletedOnboarding && CircadianWelcomeResolver.isLateNightOnboardingWindow(now, in: timeZone) {
                return .night
            }
            if autoNightHoursEnabled && isNurseryNightHour(now, in: timeZone) {
                return .night
            }
            return .day
        }
    }
}
