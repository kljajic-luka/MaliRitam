import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("WOW-001 — Circadian Welcome, Theme Override & World Day Label")
struct CircadianWelcomeTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func makeDate(year: Int = 2026, month: Int = 11, day: Int = 27, hour: Int, minute: Int) throws -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = belgrade
        return try #require(
            cal.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))
        )
    }

    @Test("CircadianWelcomeResolver classifies all 24-hour boundary hours accurately")
    func circadianPeriodBoundaries() throws {
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 22, minute: 59), in: belgrade) == .evening)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 23, minute: 0), in: belgrade) == .lateNight)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 3, minute: 17), in: belgrade) == .lateNight)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 4, minute: 59), in: belgrade) == .lateNight)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 5, minute: 0), in: belgrade) == .morning)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 10, minute: 59), in: belgrade) == .morning)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 11, minute: 0), in: belgrade) == .day)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 18, minute: 59), in: belgrade) == .day)
        #expect(CircadianWelcomeResolver.period(for: try makeDate(hour: 19, minute: 0), in: belgrade) == .evening)

        let formatted = CircadianWelcomeResolver.formattedLocalTime(
            try makeDate(hour: 3, minute: 17),
            in: belgrade
        )
        #expect(formatted == "03:17")
    }

    @Test("FD #23: fresh install defaults autoNightHoursEnabled = true so Home stays Night v3 after 3 a.m. welcome")
    func freshInstallNightStaysNightAfterWelcome() throws {
        let night0317 = try makeDate(hour: 3, minute: 17)
        let morning = try makeDate(hour: 8, minute: 30)
        let defaults = UserPreferences()
        #expect(defaults.themePreference == .system)
        #expect(defaults.autoNightHoursEnabled == true)
        #expect(defaults.hasCompletedOnboarding == false)

        func resolveDefault(
            pref: ThemePreference = defaults.themePreference,
            at date: Date,
            onboarded: Bool = true
        ) -> ResolvedTheme {
            ThemeResolver.resolve(
                preference: pref, autoNightHoursEnabled: defaults.autoNightHoursEnabled,
                systemIsDark: false, now: date, timeZone: belgrade, hasCompletedOnboarding: onboarded
            )
        }

        #expect(resolveDefault(at: night0317, onboarded: false) == .night)
        #expect(resolveDefault(at: night0317, onboarded: true) == .night)
        #expect(resolveDefault(at: try makeDate(hour: 20, minute: 59)) == .day)
        #expect(resolveDefault(at: try makeDate(hour: 21, minute: 0)) == .night)
        #expect(resolveDefault(at: try makeDate(hour: 6, minute: 29)) == .night)
        #expect(resolveDefault(at: try makeDate(hour: 6, minute: 30)) == .day)
        #expect(resolveDefault(at: morning, onboarded: false) == .day)
        #expect(resolveDefault(pref: .day, at: night0317) == .day)
        #expect(resolveDefault(pref: .night, at: morning) == .night)
    }

    @Test("FD #23: moon/sun toggle overrides fresh-install Night at 03:17 until 07:00 and clears on re-toggle")
    func moonSunToggleOverridesFreshInstallNight() throws {
        let night0317 = try makeDate(hour: 3, minute: 17)
        let d0629 = try makeDate(hour: 6, minute: 29)
        let d0700 = try makeDate(hour: 7, minute: 0)
        let d2100 = try makeDate(hour: 21, minute: 0)

        var prefs = UserPreferences(hasCompletedOnboarding: true)
        #expect(prefs.autoNightHoursEnabled == true)

        let toDay = ThemeResolver.toggledOverride(
            preferences: prefs, systemIsDark: false, now: night0317, timeZone: belgrade
        )
        #expect(toDay == QuickThemeOverride(theme: .day, expiresAtUtc: d0700))
        #expect(
            ThemeResolver.resolve(
                preference: prefs.themePreference, autoNightHoursEnabled: prefs.autoNightHoursEnabled,
                systemIsDark: false, now: night0317, timeZone: belgrade, quickOverride: toDay
            ) == .day
        )
        #expect(
            ThemeResolver.resolve(
                preference: prefs.themePreference, autoNightHoursEnabled: prefs.autoNightHoursEnabled,
                systemIsDark: false, now: d0629, timeZone: belgrade, quickOverride: toDay
            ) == .day
        )

        prefs.quickThemeOverride = toDay
        #expect(
            ThemeResolver.toggledOverride(
                preferences: prefs, systemIsDark: false, now: night0317, timeZone: belgrade
            ) == nil
        )
        #expect(
            ThemeResolver.resolve(
                preference: prefs.themePreference, autoNightHoursEnabled: prefs.autoNightHoursEnabled,
                systemIsDark: false, now: d0700, timeZone: belgrade, quickOverride: toDay
            ) == .day
        )
        #expect(
            ThemeResolver.resolve(
                preference: prefs.themePreference, autoNightHoursEnabled: prefs.autoNightHoursEnabled,
                systemIsDark: false, now: d2100, timeZone: belgrade, quickOverride: toDay
            ) == .night
        )
    }

    @Test("FD #23: existing installs keep saved autoNightHoursEnabled = false; fresh store and erase default to true")
    func existingInstallPreservedAndFreshStoreDefaultsTrue() async throws {
        let night0317 = try makeDate(hour: 3, minute: 17)

        let explicitOffJSON = Data(#"{"autoNightHoursEnabled":false,"hasCompletedOnboarding":true}"#.utf8)
        let explicitOff = try JSONDecoder().decode(UserPreferences.self, from: explicitOffJSON)
        #expect(explicitOff.autoNightHoursEnabled == false)
        #expect(
            ThemeResolver.resolve(
                preference: explicitOff.themePreference,
                autoNightHoursEnabled: explicitOff.autoNightHoursEnabled,
                systemIsDark: false,
                now: night0317,
                timeZone: belgrade,
                hasCompletedOnboarding: true
            ) == .day
        )
        #expect(
            ThemeResolver.resolve(
                preference: explicitOff.themePreference,
                autoNightHoursEnabled: explicitOff.autoNightHoursEnabled,
                systemIsDark: false,
                now: night0317,
                timeZone: belgrade,
                hasCompletedOnboarding: false
            ) == .night
        )

        let legacyMissingKeyJSON = Data(#"{"hasCompletedOnboarding":true,"themePreference":"system"}"#.utf8)
        let legacyDecoded = try JSONDecoder().decode(UserPreferences.self, from: legacyMissingKeyJSON)
        #expect(legacyDecoded.autoNightHoursEnabled == false)

        let store = try SQLiteEventStore(inMemory: true)
        #expect(try await store.loadPreferences().autoNightHoursEnabled == true)

        try await store.savePreferences(UserPreferences(autoNightHoursEnabled: false))
        #expect(try await store.loadPreferences().autoNightHoursEnabled == false)

        try await store.eraseAllData()
        #expect(try await store.loadPreferences().autoNightHoursEnabled == true)
    }

    @Test("SerbianFormatter.formatWorldDayLabel formats days 1..100, falls back >=100, and rejects invalid/future")
    func worldDayLabelFormattingAndBoundaries() throws {
        let day0Now = try makeDate(year: 2026, month: 11, day: 27, hour: 3, minute: 17)
        #expect(
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: "2026-11-27", now: day0Now, timeZone: belgrade, locale: .srLatn
            ) == "Dan 1 na ovom svetu"
        )
        #expect(
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: "2026-11-27", now: day0Now, timeZone: belgrade, locale: .en
            ) == "Day 1 in this world"
        )
        #expect(
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: "2026-11-14", now: day0Now, timeZone: belgrade, locale: .srLatn
            ) == "Dan 14 na ovom svetu"
        )

        let birthDay = try makeDate(year: 2026, month: 1, day: 1, hour: 12, minute: 0)
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = belgrade
        let day99 = try #require(cal.date(byAdding: .day, value: 99, to: birthDay))
        let day100 = try #require(cal.date(byAdding: .day, value: 100, to: birthDay))

        #expect(
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: "2026-01-01", now: day99, timeZone: belgrade, locale: .srLatn
            ) == "Dan 100 na ovom svetu"
        )
        let fallback100 = SerbianFormatter.formatWorldDayLabel(
            birthDateIso: "2026-01-01", now: day100, timeZone: belgrade, locale: .srLatn
        )
        #expect(fallback100 == "3 meseca")

        #expect(
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: "2026-12-01", now: day0Now, timeZone: belgrade, locale: .srLatn
            ) == nil
        )
        #expect(
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: "not-a-date", now: day0Now, timeZone: belgrade, locale: .srLatn
            ) == nil
        )
    }
}
