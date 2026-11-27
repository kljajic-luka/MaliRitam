import Foundation

/// Local time-of-day periods used to adapt the 3-step onboarding welcome tone and
/// zero-flash 3 a.m. dark-nursery entry.
public enum CircadianPeriod: String, Equatable, CaseIterable, Sendable {
    case lateNight
    case morning
    case day
    case evening
}

/// Pure resolver for circadian onboarding period (`23:00..<05:00` late night) and
/// local 24-hour clock formatting.
public enum CircadianWelcomeResolver {
    public static func period(for date: Date, in timeZone: TimeZone) -> CircadianPeriod {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let hour = calendar.component(.hour, from: date)
        switch hour {
        case 23, 0..<5:
            return .lateNight
        case 5..<11:
            return .morning
        case 11..<19:
            return .day
        default:
            return .evening
        }
    }

    public static func isLateNightOnboardingWindow(_ date: Date, in timeZone: TimeZone) -> Bool {
        period(for: date, in: timeZone) == .lateNight
    }

    public static func formattedLocalTime(_ date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
    }
}
