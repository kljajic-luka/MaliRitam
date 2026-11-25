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

    @Test("Nighttime silence strictly suppresses Home feedback card from 20:00 through 08:59")
    func nighttimeSuppressionAcrossBoundaries() throws {
        let silentHours: [(Int, Int)] = [(20, 0), (20, 1), (23, 59), (0, 0), (3, 15), (8, 59)]
        for (hour, minute) in silentHours {
            let now = try localDate(year: 2026, month: 11, day: 25, hour: hour, minute: minute)
            #expect(
                !FeedbackPromptEligibility.isEligible(
                    activeLoggedDays: 5,
                    now: now,
                    timeZone: belgradeTZ,
                    hasDismissedOrOpened: false
                ),
                "Expected suppression at \(hour):\(minute)"
            )
        }

        let allowedHours: [(Int, Int)] = [(9, 0), (14, 30), (19, 59)]
        for (hour, minute) in allowedHours {
            let now = try localDate(year: 2026, month: 11, day: 25, hour: hour, minute: minute)
            #expect(
                FeedbackPromptEligibility.isEligible(
                    activeLoggedDays: 3,
                    now: now,
                    timeZone: belgradeTZ,
                    hasDismissedOrOpened: false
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
                    activeLoggedDays: days,
                    now: daytime,
                    timeZone: belgradeTZ,
                    hasDismissedOrOpened: false
                )
            )
        }

        let day1a = try localDate(year: 2026, month: 11, day: 21, hour: 10)
        let day1b = try localDate(year: 2026, month: 11, day: 21, hour: 16)
        let day2 = try localDate(year: 2026, month: 11, day: 22, hour: 11)
        let day3Deleted = try localDate(year: 2026, month: 11, day: 23, hour: 12)
        let day4 = try localDate(year: 2026, month: 11, day: 24, hour: 9)

        let eventsTwoDays = [
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day1a, timeZone: belgradeTZ, payload: .diaper(DiaperDetails(diaperType: .wet))),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day1b, timeZone: belgradeTZ, payload: .feed(FeedDetails(method: .breast))),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: day2, timeZone: belgradeTZ, payload: .diaper(DiaperDetails(diaperType: .dirty))),
            BabyEvent(
                occurredAtUtc: day3Deleted,
                enteredTimeZoneId: belgradeTZ.identifier,
                enteredUtcOffsetSeconds: belgradeTZ.secondsFromGMT(for: day3Deleted),
                payload: .diaper(DiaperDetails(diaperType: .wet)),
                createdAtUtc: day3Deleted,
                updatedAtUtc: day3Deleted,
                deletedAtUtc: day3Deleted
            ),
        ]
        #expect(FeedbackPromptEligibility.countActiveLoggedDays(events: eventsTwoDays, timeZone: belgradeTZ) == 2)
        #expect(
            !FeedbackPromptEligibility.isEligible(
                events: eventsTwoDays, preferences: UserPreferences(), now: daytime, timeZone: belgradeTZ))

        let eventsThreeDays =
            eventsTwoDays + [
                SyntheticFixtures.makeEvent(
                    occurredAtUtc: day4, timeZone: belgradeTZ, payload: .feed(FeedDetails(method: .bottle)))
            ]
        #expect(FeedbackPromptEligibility.countActiveLoggedDays(events: eventsThreeDays, timeZone: belgradeTZ) == 3)
        #expect(
            FeedbackPromptEligibility.isEligible(
                events: eventsThreeDays, preferences: UserPreferences(), now: daytime, timeZone: belgradeTZ))
    }

    @Test("Permanent dismiss flag suppresses Home feedback card forever and persists in SQLite")
    func permanentDismissAndLegacyPreferencesDecoding() async throws {
        let daytime = try localDate(year: 2026, month: 11, day: 25, hour: 14, minute: 0)
        var prefs = UserPreferences(hasDismissedHomeFeedbackPrompt: true)
        #expect(
            !FeedbackPromptEligibility.isEligible(
                activeLoggedDays: 10,
                now: daytime,
                timeZone: belgradeTZ,
                hasDismissedOrOpened: prefs.hasDismissedHomeFeedbackPrompt
            )
        )

        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }
        let store = try SQLiteEventStore(databaseURL: dbURL)
        prefs.feedbackFeatureUsage.markUsed(.ritam)
        try await store.savePreferences(prefs)
        let reloaded = try await store.loadPreferences()
        #expect(reloaded.hasDismissedHomeFeedbackPrompt)
        #expect(reloaded.feedbackFeatureUsage.usedRitam)
        #expect(!reloaded.feedbackFeatureUsage.usedNauka)

        // Legacy v1/v2 JSON without feedback keys decodes cleanly with safe defaults.
        let legacyJSON = Data(#"{"hasCompletedOnboarding":true,"preferredLocale":"en"}"#.utf8)
        let decodedLegacy = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decodedLegacy.hasCompletedOnboarding)
        #expect(decodedLegacy.preferredLocale == .en)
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

    @Test("Formatted feedback message leaks zero PII, zero timestamps, and zero Dnevna nega content")
    func zeroPIIAndZeroCareContentLeakage() throws {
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
                    FeedDetails(
                        method: .breast, breastSide: .left, leftDurationSeconds: 420, note: "tajna beleška hranjenja"))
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

        // Private Dnevna nega records exist in the user's app but are structurally absent from summary inputs.
        let privateCareItemName = "VitaminD-TajnaStavka"
        let privateCareNote = "TajnaNegaBeleška123"
        let summary = AnonymousFeatureSummary.build(
            appVersion: "1.0.0 (1)",
            preferences: prefs,
            events: events,
            hasActiveSleepDraft: false,
            hasActiveFeedDraft: false,
            timeZone: belgradeTZ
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

        for locale in [AppLocale.srLatn, AppLocale.en] {
            let messageWithSummary = FeedbackMessageBuilder.buildMessage(
                topic: .idea,
                userNote: "Sve radi glatko.",
                includeSummary: true,
                summary: summary,
                locale: locale
            )
            let forbiddenLeaks = [
                "MalenaZvezda",
                "TajniStaratelj",
                "tajna beleška hranjenja",
                "privatni opis pelene",
                "privatni opis sna",
                "privatna beleška stomak",
                privateCareItemName,
                privateCareNote,
                "Dnevna nega",
                "Daily care",
                "2026-11",
                "03:15",
                "11:40",
                "16:05",
            ]
            for leak in forbiddenLeaks {
                #expect(!messageWithSummary.contains(leak), "Unexpected leak '\(leak)' in \(locale.rawValue) output")
            }
            #expect(messageWithSummary.contains("1.0.0 (1)"))
            #expect(messageWithSummary.contains("3-6d"))

            let messageWithoutSummary = FeedbackMessageBuilder.buildMessage(
                topic: .calmAndClear,
                userNote: nil,
                includeSummary: false,
                summary: summary,
                locale: locale
            )
            #expect(!messageWithoutSummary.contains("3-6d"))
            #expect(!messageWithoutSummary.contains("1.0.0 (1)"))
        }
    }
}
