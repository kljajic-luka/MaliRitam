import Foundation

/// When Home shows its bare night layout: header, hero, Zajedno banner, `Prikaži sve` and the pads
/// (`ADR-042` decision 5, bedside spec §3).
///
/// Both must hold: the Night look is showing (automatic hours, the moon toggle or system Dark Mode)
/// and the local time is inside the Night Calm window, 21:00–07:00 (`MotionResolver.isNightCalm`).
/// Dark Mode by day keeps the full Home, and tapping the sun before 07:00 brings the full Home back.
public enum BedsideNightLayoutRule {
    public static func showsBareNightHome(resolvedTheme: ResolvedTheme, date: Date, timeZone: TimeZone) -> Bool {
        resolvedTheme == .night && MotionResolver.isNightCalm(date: date, timeZone: timeZone)
    }
}
