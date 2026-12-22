import Foundation

/// When Home shows its bare night layout: header, hero, Zajedno banner, `Prikaži sve` and the pads
/// (`ADR-042` decision 5, bedside spec §3).
///
/// Both must hold: the Night look is showing (automatic hours, the moon toggle or system Dark Mode)
/// and the local time is inside the Night Calm window, 21:00–07:00 (`MotionResolver.isNightCalm`).
/// Dark Mode by day stays full; automatic hours alone end the Night look, and so the bare Home, at 06:30.
public enum BedsideNightLayoutRule {
    public static func showsBareNightHome(resolvedTheme: ResolvedTheme, date: Date, timeZone: TimeZone) -> Bool {
        resolvedTheme == .night && MotionResolver.isNightCalm(date: date, timeZone: timeZone)
    }
}

/// When Home stands still (`FD #32` Q18): a press only changes shade, the tray and the pill fade without sliding,
/// and the hedgehog does not move or answer a tap.
///
/// Either is enough: the Night look is showing, at any hour, or the local time is inside the Night Calm window.
/// This is the one meaning of night for all motion on Home; by day, in the Day look, nothing changes.
public enum HomeNightStillness {
    public static func isStill(resolvedTheme: ResolvedTheme, date: Date, timeZone: TimeZone) -> Bool {
        resolvedTheme == .night || MotionResolver.isNightCalm(date: date, timeZone: timeZone)
    }

    public static func isStill(resolvedTheme: ResolvedTheme, clock: any Clock) -> Bool {
        isStill(resolvedTheme: resolvedTheme, date: clock.now, timeZone: clock.timeZone)
    }
}
