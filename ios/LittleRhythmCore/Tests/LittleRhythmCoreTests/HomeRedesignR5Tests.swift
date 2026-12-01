import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Build #1 Redesign R5 — Header Override, MorningSummary & Wet Diapers")
struct HomeRedesignR5Tests {
    private let belgradeTZ = SyntheticFixtures.belgradeTZ

    private func belgrade(month: Int = 11, day: Int, hour: Int, minute: Int = 0) -> Date {
        SyntheticFixtures.date(in: belgradeTZ, year: 2026, month: month, day: day, hour: hour, minute: minute)
    }

    private func sleepEvent(start: Date, end: Date, babyId: UUID = BabyProfile.defaultBabyId) -> BabyEvent {
        var event = SyntheticFixtures.makeEvent(
            occurredAtUtc: start, timeZone: belgradeTZ, payload: .sleep(SleepDetails(endedAtUtc: end))
        )
        event.babyId = babyId
        return event
    }

    private func morning(
        _ events: [BabyEvent], hour: Int, minute: Int = 0, theme: ResolvedTheme = .day, activeTimer: Bool = false
    ) -> MorningSummary? {
        MorningSummary.build(
            events: events, now: belgrade(day: 30, hour: hour, minute: minute),
            timeZone: belgradeTZ, resolvedTheme: theme, hasActiveTimer: activeTimer,
            babyId: BabyProfile.defaultBabyId
        )
    }

    @Test("ThemeResolver quick override beats clock/system until next 21:00 or 07:00 switch and clears on re-toggle")
    func quickThemeOverrideClockSystemAndExpiry() {
        let noon = belgrade(day: 29, hour: 12, minute: 30)
        let before21 = belgrade(day: 29, hour: 20, minute: 59)
        let at21 = belgrade(day: 29, hour: 21, minute: 0)
        let at02 = belgrade(day: 30, hour: 2, minute: 15)
        let before07 = belgrade(day: 30, hour: 6, minute: 59)
        let at07 = belgrade(day: 30, hour: 7, minute: 0)

        let autoPrefs = UserPreferences(themePreference: .system, autoNightHoursEnabled: true)
        let dayToNight = ThemeResolver.toggledOverride(
            preferences: autoPrefs, systemIsDark: false, now: noon, timeZone: belgradeTZ
        )
        #expect(dayToNight == QuickThemeOverride(theme: .night, expiresAtUtc: at21))
        #expect(
            ThemeResolver.resolve(
                preference: .system, autoNightHoursEnabled: true, systemIsDark: false,
                now: before21, timeZone: belgradeTZ, quickOverride: dayToNight
            ) == .night
        )
        var overriddenPrefs = autoPrefs
        overriddenPrefs.quickThemeOverride = dayToNight
        #expect(
            ThemeResolver.toggledOverride(
                preferences: overriddenPrefs, systemIsDark: false, now: noon, timeZone: belgradeTZ
            ) == nil
        )

        let manualPrefs = UserPreferences(themePreference: .system, autoNightHoursEnabled: false)
        let nightToDay = ThemeResolver.toggledOverride(
            preferences: manualPrefs, systemIsDark: true, now: at02, timeZone: belgradeTZ
        )
        #expect(nightToDay == QuickThemeOverride(theme: .day, expiresAtUtc: at07))
        #expect(
            ThemeResolver.resolve(
                preference: .system, autoNightHoursEnabled: false, systemIsDark: true,
                now: before07, timeZone: belgradeTZ, quickOverride: nightToDay
            ) == .day
        )
        #expect(
            ThemeResolver.resolve(
                preference: .system, autoNightHoursEnabled: false, systemIsDark: true,
                now: at07, timeZone: belgradeTZ, quickOverride: nightToDay
            ) == .night
        )
        #expect(
            ThemeResolver.nextAutoSwitchDate(after: belgrade(day: 29, hour: 22, minute: 10), in: belgradeTZ) == at07)
    }

    @Test("QuickThemeOverride handles Belgrade DST switches and strips cleanly for backup")
    func quickThemeOverrideDSTAndBackupStripping() throws {
        let spring07 = belgrade(month: 3, day: 29, hour: 7)
        let fall07 = belgrade(month: 10, day: 25, hour: 7)
        #expect(
            ThemeResolver.nextAutoSwitchDate(after: belgrade(month: 3, day: 28, hour: 22), in: belgradeTZ) == spring07)
        #expect(
            ThemeResolver.nextAutoSwitchDate(after: belgrade(month: 10, day: 24, hour: 22), in: belgradeTZ) == fall07)

        let prefs = UserPreferences(quickThemeOverride: QuickThemeOverride(theme: .night, expiresAtUtc: spring07))
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: try JSONEncoder().encode(prefs))
        #expect(decoded.quickThemeOverride == prefs.quickThemeOverride)
        #expect(prefs.strippedForBackup().quickThemeOverride == nil)
    }

    @Test("MorningSummary enforces 07:00–11:00 Day-only no-timer gate and hides when night has no data")
    func morningSummaryVisibilityGates() {
        let nightSleep = [
            sleepEvent(start: belgrade(day: 29, hour: 21, minute: 30), end: belgrade(day: 30, hour: 2, minute: 40))
        ]
        #expect(morning(nightSleep, hour: 6, minute: 59) == nil)
        #expect(morning(nightSleep, hour: 7, minute: 0) != nil)
        #expect(morning(nightSleep, hour: 10, minute: 59) != nil)
        #expect(morning(nightSleep, hour: 11, minute: 0) == nil)
        #expect(morning(nightSleep, hour: 7, theme: .night) == nil)
        #expect(morning(nightSleep, hour: 7, activeTimer: true) == nil)
        #expect(morning([], hour: 7) == nil)

        let nonNight = [
            sleepEvent(start: belgrade(day: 30, hour: 8, minute: 30), end: belgrade(day: 30, hour: 9, minute: 20)),
            sleepEvent(start: belgrade(day: 29, hour: 18, minute: 0), end: belgrade(day: 29, hour: 19, minute: 30)),
        ]
        #expect(morning(nonNight, hour: 9, minute: 30) == nil)
    }

    @Test("MorningSummary merges overlapping sleeps, computes wakings/longest stretch, and formats Serbian plurals")
    func morningSummaryStatsAndBilingualPlurals() throws {
        let events = [
            sleepEvent(start: belgrade(day: 29, hour: 21, minute: 0), end: belgrade(day: 30, hour: 2, minute: 10)),
            sleepEvent(start: belgrade(day: 30, hour: 2, minute: 0), end: belgrade(day: 30, hour: 2, minute: 10)),
            sleepEvent(start: belgrade(day: 30, hour: 2, minute: 40), end: belgrade(day: 30, hour: 4, minute: 30)),
            sleepEvent(start: belgrade(day: 30, hour: 5, minute: 0), end: belgrade(day: 30, hour: 6, minute: 45)),
        ]
        let summary = try #require(morning(events, hour: 8, minute: 15))
        #expect(summary.wakingsCount == 2 && summary.longestSleepSeconds == Double(5 * 3_600 + 10 * 60))
        let serbian = SerbianFormatter.formatMorningBubble(summary, locale: .srLatn)
        #expect(serbian == "Dobro jutro. Noćas 2 buđenja, najduži san 5 h 10 min." && !serbian.contains("!"))
        #expect(
            SerbianFormatter.formatMorningBubble(summary, locale: .en)
                == "Good morning. Last night: 2 wakings, longest sleep 5 h 10 min."
        )

        let one = MorningSummary(wakingsCount: 1, longestSleepSeconds: 4 * 3_600, nightFeedCount: 0)
        let zero = MorningSummary(wakingsCount: 0, longestSleepSeconds: 6 * 3_600, nightFeedCount: 0)
        #expect(
            SerbianFormatter.formatMorningBubble(one, locale: .srLatn)
                == "Dobro jutro. Noćas 1 buđenje, najduži san 4 h.")
        #expect(SerbianFormatter.formatMorningBubble(zero, locale: .srLatn) == "Dobro jutro. Noćas najduži san 6 h.")

        let feedEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: belgrade(day: 30, hour: 3), timeZone: belgradeTZ,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )
        let feedOnly = try #require(morning([feedEvent], hour: 8, minute: 15))
        #expect(SerbianFormatter.formatMorningBubble(feedOnly, locale: .srLatn) == "Dobro jutro. Noćas 1 hranjenje.")

        let fiveWakings = MorningSummary(wakingsCount: 5, longestSleepSeconds: 2 * 3_600, nightFeedCount: 0)
        #expect(
            SerbianFormatter.formatMorningBubble(fiveWakings, locale: .srLatn)
                == "Dobro jutro. Noćas 5 buđenja, najduži san 2 h."
        )
        let fiveFeeds = MorningSummary(wakingsCount: 0, longestSleepSeconds: nil, nightFeedCount: 5)
        #expect(SerbianFormatter.formatMorningBubble(fiveFeeds, locale: .srLatn) == "Dobro jutro. Noćas 5 hranjenja.")

        var deletedSleep = sleepEvent(
            start: belgrade(day: 29, hour: 22, minute: 0), end: belgrade(day: 30, hour: 4, minute: 0)
        )
        deletedSleep.deletedAtUtc = belgrade(day: 30, hour: 5)
        let otherBabySleep = sleepEvent(
            start: belgrade(day: 29, hour: 22, minute: 0), end: belgrade(day: 30, hour: 4, minute: 0),
            babyId: UUID()
        )
        #expect(morning([deletedSleep, otherBabySleep], hour: 8, minute: 15) == nil)
    }

    @Test("HomeDanasSummary separates wet diapers (.wet/.both) from dirty-only diapers")
    func wetDiaperCountExcludesDirtyOnly() {
        let now = belgrade(day: 30, hour: 14)
        let dirty = SyntheticFixtures.makeEvent(
            occurredAtUtc: belgrade(day: 30, hour: 10), timeZone: belgradeTZ,
            payload: .diaper(DiaperDetails(diaperType: .dirty))
        )
        let wet = SyntheticFixtures.makeEvent(
            occurredAtUtc: belgrade(day: 30, hour: 12), timeZone: belgradeTZ,
            payload: .diaper(DiaperDetails(diaperType: .wet))
        )
        let dirtyOnly = HomeDanasSummary.build(events: [dirty], clock: FixedClock(now: now, timeZone: belgradeTZ))
        #expect(dirtyOnly.today.diaperCount == 1 && dirtyOnly.today.wetDiaperCount == nil)
        let mixed = HomeDanasSummary.build(events: [dirty, wet], clock: FixedClock(now: now, timeZone: belgradeTZ))
        #expect(mixed.today.diaperCount == 2 && mixed.today.wetDiaperCount == 1)
    }
}
