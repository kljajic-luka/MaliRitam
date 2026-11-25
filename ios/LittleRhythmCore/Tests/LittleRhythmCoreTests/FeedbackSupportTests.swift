import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Feedback Eligibility, Anonymous Summary & Zero-PII Message Builder")
struct FeedbackSupportTests {
    private let belgradeTZ = SyntheticFixtures.belgradeTZ

    private func localDate(
        year: Int,
        month: Int,
        day: Int,
        hour: Int,
        minute: Int = 0
    ) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgradeTZ
        let comps = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: comps))
    }

    private func makeSensitiveDataset() throws -> (UserPreferences, [BabyEvent]) {
        let day1 = try localDate(year: 2026, month: 11, day: 21, hour: 3, minute: 15)
        let day2 = try localDate(year: 2026, month: 11, day: 22, hour: 11, minute: 40)
        let day3 = try localDate(year: 2026, month: 11, day: 23, hour: 16, minute: 5)
        let day4 = try localDate(year: 2026, month: 11, day: 24, hour: 10, minute: 0)

        var usage = FeedbackFeatureUsage()
        usage.markUsed(.ritam)
        usage.markUsed(.handoff)

        let prefs = UserPreferences(
            themePreference: .night,
            sleepLiveActivityEnabled: true,
            optionalBabyNickname: "MalenaZvezda",
            preferredLocale: .srLatn,
            homeWidgetEnabled: true,
            optionalCaregiverName: "TajniStaratelj",
            lastBackupExportedAtUtc: day4,
            feedbackFeatureUsage: usage
        )
        let events = [
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day1,
                timeZone: belgradeTZ,
                payload: .feed(
                    FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 420, note: "tajna beleška"))
            ),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day2,
                timeZone: belgradeTZ,
                payload: .diaper(DiaperDetails(diaperType: .wet, note: "privatni opis pelene"))
            ),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day3,
                timeZone: belgradeTZ,
                payload: .sleep(SleepDetails(endedAtUtc: day3.addingTimeInterval(3600), note: "privatni opis sna"))
            ),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day4,
                timeZone: belgradeTZ,
                payload: .tummyTime(TummyTimeDetails(durationMinutes: 10, note: "privatna beleška stomak"))
            ),
        ]
        return (prefs, events)
    }

    @Test("Nighttime silence strictly suppresses Home feedback card from 20:00 through 08:59")
    func nighttimeSuppressionAcrossBoundaries() throws {
        let silentHours: [(Int, Int)] = [(20, 0), (20, 1), (23, 59), (0, 0), (3, 15), (8, 59)]
        for (hour, minute) in silentHours {
            let now = try localDate(year: 2026, month: 11, day: 25, hour: hour, minute: minute)
            #expect(
                !FeedbackPromptEligibility.isEligible(
                    activeLoggedDays: 5, now: now, timeZone: belgradeTZ, hasDismissedOrOpened: false
                ),
                "Expected suppression at \(hour):\(minute)"
            )
        }

        let allowedHours: [(Int, Int)] = [(9, 0), (14, 30), (19, 59)]
        for (hour, minute) in allowedHours {
            let now = try localDate(year: 2026, month: 11, day: 25, hour: hour, minute: minute)
            #expect(
                FeedbackPromptEligibility.isEligible(
                    activeLoggedDays: 3, now: now, timeZone: belgradeTZ, hasDismissedOrOpened: false
                ),
                "Expected eligibility at \(hour):\(minute)"
            )
        }
    }

    @Test("Active logged days gate requires >= 3 distinct non-deleted local days")
    func activeDaysThresholdAndDeletedExclusion() throws {
        let daytime = try localDate(year: 2026, month: 11, day: 25, hour: 13, minute: 0)
        for days in [0, 1, 2] {
            #expect(
                !FeedbackPromptEligibility.isEligible(
                    activeLoggedDays: days, now: daytime, timeZone: belgradeTZ, hasDismissedOrOpened: false
                ))
        }

        let day1a = try localDate(year: 2026, month: 11, day: 21, hour: 10)
        let day1b = try localDate(year: 2026, month: 11, day: 21, hour: 16)
        let day2 = try localDate(year: 2026, month: 11, day: 22, hour: 11)
        let day3Deleted = try localDate(year: 2026, month: 11, day: 23, hour: 12)
        let day4 = try localDate(year: 2026, month: 11, day: 24, hour: 9)

        let deletedEvent = BabyEvent(
            occurredAtUtc: day3Deleted,
            enteredTimeZoneId: belgradeTZ.identifier,
            enteredUtcOffsetSeconds: belgradeTZ.secondsFromGMT(for: day3Deleted),
            payload: .diaper(DiaperDetails(diaperType: .wet)),
            createdAtUtc: day3Deleted,
            updatedAtUtc: day3Deleted,
            deletedAtUtc: day3Deleted
        )
        let twoDays = [
            SyntheticFixtures.makeEvent(occurredAtUtc: day1a, timeZone: belgradeTZ, payload: .diaper(DiaperDetails())),
            SyntheticFixtures.makeEvent(occurredAtUtc: day1b, timeZone: belgradeTZ, payload: .feed(FeedDetails())),
            SyntheticFixtures.makeEvent(occurredAtUtc: day2, timeZone: belgradeTZ, payload: .diaper(DiaperDetails())),
            deletedEvent,
        ]
        #expect(FeedbackPromptEligibility.countActiveLoggedDays(events: twoDays, timeZone: belgradeTZ) == 2)
        #expect(
            !FeedbackPromptEligibility.isEligible(
                events: twoDays, preferences: UserPreferences(), now: daytime, timeZone: belgradeTZ
            ))

        let threeDays =
            twoDays + [
                SyntheticFixtures.makeEvent(occurredAtUtc: day4, timeZone: belgradeTZ, payload: .feed(FeedDetails()))
            ]
        #expect(FeedbackPromptEligibility.countActiveLoggedDays(events: threeDays, timeZone: belgradeTZ) == 3)
        #expect(
            FeedbackPromptEligibility.isEligible(
                events: threeDays, preferences: UserPreferences(), now: daytime, timeZone: belgradeTZ
            ))
    }

    @Test("Permanent dismiss suppresses Home feedback card forever and persists in SQLite")
    func permanentDismissAndLegacyPreferencesDecoding() async throws {
        let daytime = try localDate(year: 2026, month: 11, day: 25, hour: 14, minute: 0)
        let (_, events) = try makeSensitiveDataset()
        var prefs = UserPreferences(hasDismissedHomeFeedbackPrompt: true)

        #expect(
            !FeedbackPromptEligibility.isEligible(
                activeLoggedDays: 10, now: daytime, timeZone: belgradeTZ, hasDismissedOrOpened: true
            ))
        #expect(
            !FeedbackPromptEligibility.isEligible(
                events: events, preferences: prefs, now: daytime, timeZone: belgradeTZ
            ))

        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try SQLiteEventStore(databaseURL: dbURL)
        prefs.feedbackFeatureUsage.markUsed(.ritam)
        try await store.savePreferences(prefs)
        let reloaded = try await store.loadPreferences()
        #expect(reloaded.hasDismissedHomeFeedbackPrompt)
        #expect(reloaded.feedbackFeatureUsage.usedRitam)
        #expect(!reloaded.feedbackFeatureUsage.usedNauka)

        let legacyJSON = Data(#"{"hasCompletedOnboarding":true,"preferredLocale":"en"}"#.utf8)
        let decodedLegacy = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decodedLegacy.hasCompletedOnboarding)
        #expect(!decodedLegacy.hasDismissedHomeFeedbackPrompt)
        #expect(decodedLegacy.feedbackFeatureUsage == FeedbackFeatureUsage())
    }

    @Test("ActiveDaysBucket maps coarse privacy buckets accurately")
    func coarseActiveDaysBuckets() {
        #expect(ActiveDaysBucket.from(activeLoggedDays: 0) == .under3)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 2) == .under3)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 3) == .days3To6)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 6) == .days3To6)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 7) == .days7To13)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 13) == .days7To13)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 14) == .days14Plus)
        #expect(ActiveDaysBucket.from(activeLoggedDays: 45) == .days14Plus)
    }

    @Test("AnonymousFeatureSummary captures coarse bucket and 9 boolean usage flags only")
    func summaryCapturesCoarseBucketAndBooleanFlags() throws {
        let (prefs, events) = try makeSensitiveDataset()
        let summary = AnonymousFeatureSummary.build(
            appVersion: "1.0.0 (1)", preferences: prefs, events: events, timeZone: belgradeTZ
        )
        #expect(summary.activeDaysBucket == .days3To6)
        #expect(summary.usedNursingTimer)
        #expect(!summary.usedSleepTimer)
        #expect(summary.usedLiveActivity)
        #expect(summary.usedHomeWidget)
        #expect(summary.usedRitam)
        #expect(!summary.usedNauka)
        #expect(summary.usedHandoff)
        #expect(!summary.usedCheckup)
        #expect(summary.usedBackup)
    }

    @Test("FeedbackMessageBuilder leaks zero PII, zero timestamps, and zero Dnevna nega content")
    func messageBuilderLeaksZeroPIIAndRespectsOptIn() throws {
        let (prefs, events) = try makeSensitiveDataset()
        let summary = AnonymousFeatureSummary.build(
            appVersion: "1.0.0 (1)", preferences: prefs, events: events, timeZone: belgradeTZ
        )
        let forbiddenLeaks = [
            "MalenaZvezda", "TajniStaratelj", "tajna beleška", "privatni opis pelene",
            "privatni opis sna", "privatna beleška stomak", "Dnevna nega", "Daily care",
            "2026-11", "03:15", "11:40", "16:05",
        ]

        for locale in [AppLocale.srLatn, AppLocale.en] {
            let withSummary = FeedbackMessageBuilder.buildMessage(
                topic: .idea, userNote: "Sve radi glatko.", includeSummary: true, summary: summary, locale: locale
            )
            for leak in forbiddenLeaks {
                #expect(!withSummary.contains(leak), "Unexpected leak '\(leak)' in \(locale.rawValue)")
            }
            #expect(withSummary.contains("1.0.0 (1)"))
            #expect(withSummary.contains("3-6d"))

            let withoutSummary = FeedbackMessageBuilder.buildMessage(
                topic: .calmAndClear, userNote: nil, includeSummary: false, summary: summary, locale: locale
            )
            #expect(!withoutSummary.contains("3-6d"))
            #expect(!withoutSummary.contains("1.0.0 (1)"))
        }
    }
}
