#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
import Foundation
import LittleRhythmCore

/// Deterministic synthetic scenario seeder compiled ONLY in `Debug` and `BetaSynthetic` builds.
/// Completely compiled out in `Release` (`LR_ALLOW_SYNTHETIC_FIXTURES` undefined).
enum UITestScenarioSeeder {
    struct SeedOutcome: Sendable {
        let initialTab: MainTab
        let initialUndoBanner: UndoBannerState?
        let simulateStorageUnavailable: Bool

        init(
            initialTab: MainTab,
            initialUndoBanner: UndoBannerState?,
            simulateStorageUnavailable: Bool = false
        ) {
            self.initialTab = initialTab
            self.initialUndoBanner = initialUndoBanner
            self.simulateStorageUnavailable = simulateStorageUnavailable
        }
    }

    static func seed(
        scenario: String,
        repository: any EventRepository & CareRepository,
        clock: any Clock
    ) async throws -> SeedOutcome {
        let now = clock.now
        let tz = clock.timeZone
        let babyId = BabyProfile.defaultBabyId

        switch scenario {
        case "onboarding-light":
            try await seedEmpty(
                repository: repository,
                babyId: babyId,
                hasCompletedOnboarding: false,
                theme: .day,
                now: now
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "onboarding-dark":
            try await seedEmpty(
                repository: repository,
                babyId: babyId,
                hasCompletedOnboarding: false,
                theme: .night,
                now: now
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "home-empty-light":
            try await seedEmpty(
                repository: repository,
                babyId: babyId,
                hasCompletedOnboarding: true,
                theme: .day,
                now: now
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "home-empty-formula", "home-empty-breastfeeding":
            try await seedEmpty(
                repository: repository,
                babyId: babyId,
                hasCompletedOnboarding: true,
                theme: .day,
                feedingMode: scenario == "home-empty-formula" ? .formula : .breastfeeding,
                now: now
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "home-3day-gap-light":
            try await seedThreeDayGap(
                repository: repository,
                babyId: babyId,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "home-populated-light":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .day,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "home-populated-dark":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .night,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "home-active-timers-dark":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .night,
                now: now,
                timeZone: tz
            )
            let sleepStart = now.addingTimeInterval(-42 * 60)
            let sleepDraft = ActiveSleepDraft(
                id: UUID(uuid: (0xA1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)),
                babyId: babyId,
                startedAtUtc: sleepStart,
                enteredTimeZoneId: tz.identifier,
                enteredUtcOffsetSeconds: tz.secondsFromGMT(for: sleepStart),
                tags: [.crib],
                createdAtUtc: sleepStart
            )
            try await repository.saveActiveSleepDraft(sleepDraft)

            let feedStart = now.addingTimeInterval(-8 * 60)
            let feedResumed = now.addingTimeInterval(-5 * 60)
            let feedDraft = ActiveFeedDraft(
                id: UUID(uuid: (0xA2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1)),
                babyId: babyId,
                startedAtUtc: feedStart,
                enteredTimeZoneId: tz.identifier,
                enteredUtcOffsetSeconds: tz.secondsFromGMT(for: feedStart),
                activeSide: .left,
                isPaused: false,
                lastResumedAtUtc: feedResumed,
                leftAccumulatedSeconds: 180,
                rightAccumulatedSeconds: 0,
                createdAtUtc: feedStart
            )
            try await repository.saveActiveFeedDraft(feedDraft)
            return SeedOutcome(initialTab: .home, initialUndoBanner: nil)

        case "ritam-day-two-light", "ritam-day-two-dark":
            try await seedRitamDayTwo(
                repository: repository,
                babyId: babyId,
                theme: scenario == "ritam-day-two-light" ? .day : .night,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .rhythm, initialUndoBanner: nil)

        case "ritam-light":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .day,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .rhythm, initialUndoBanner: nil)

        case "ritam-dark":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .night,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .rhythm, initialUndoBanner: nil)

        case "nauka-light":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .day,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .science, initialUndoBanner: nil)

        case "zapisi-care-light":
            _ = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .day,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(initialTab: .history, initialUndoBanner: nil)

        case "home-saved-undo":
            let latestEvent = try await seedRichSevenDayDataset(
                repository: repository,
                babyId: babyId,
                theme: .day,
                now: now,
                timeZone: tz
            )
            return SeedOutcome(
                initialTab: .home,
                initialUndoBanner: latestEvent.map { .created($0) }
            )

        case "storageUnavailable", "storage-unavailable":
            try await seedEmpty(
                repository: repository,
                babyId: babyId,
                hasCompletedOnboarding: true,
                theme: .day,
                now: now
            )
            return SeedOutcome(
                initialTab: .home,
                initialUndoBanner: nil,
                simulateStorageUnavailable: true
            )

        default:
            if let bottle = try await seedBottle(scenario: scenario, repository: repository, clock: clock) {
                return bottle
            }
            return try await seedWeeks(scenario: scenario, repository: repository, clock: clock)
                ?? SeedOutcome(initialTab: .home, initialUndoBanner: nil)
        }
    }

    // MARK: - Scenario Builders

    private static func seedEmpty(
        repository: any EventRepository & CareRepository,
        babyId: UUID,
        hasCompletedOnboarding: Bool,
        theme: ThemePreference,
        feedingMode: FeedingMode = .combo,
        now: Date
    ) async throws {
        let profile = BabyProfile(
            id: babyId,
            feedingMode: feedingMode,
            createdAtUtc: now,
            updatedAtUtc: now
        )
        let prefs = UserPreferences(
            hasCompletedOnboarding: hasCompletedOnboarding,
            themePreference: theme,
            preferredLocale: .srLatn,
            activeBabyId: babyId
        )
        try await repository.replaceAllDataAtomically(
            babies: [profile],
            events: [],
            careItems: [],
            careEntries: [],
            preferences: prefs
        )
    }

    private static func seedRitamDayTwo(
        repository: any EventRepository & CareRepository,
        babyId: UUID,
        theme: ThemePreference,
        now: Date,
        timeZone: TimeZone
    ) async throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let start = calendar.startOfDay(for: now)
        let profile = BabyProfile(
            id: babyId,
            birthDateIso: isoDateDaysAgo(1, from: now, in: timeZone),
            createdAtUtc: start,
            updatedAtUtc: now
        )
        let preferences = UserPreferences(
            hasCompletedOnboarding: true,
            themePreference: theme,
            preferredLocale: .srLatn,
            activeBabyId: babyId
        )
        let sleeps = [(90, 220), (360, 470), (730, 810)].map { from, to in
            (
                from,
                EventPayload.sleep(SleepDetails(endedAtUtc: start.addingTimeInterval(Double(to * 60))))
            )
        }
        let feeds = [250, 510, 690, 925].map { minute in
            (minute, EventPayload.feed(FeedDetails(method: .bottle, volumeMl: 35)))
        }
        let diapers = [(530, DiaperType.wet), (875, DiaperType.both)].map { minute, type in
            (minute, EventPayload.diaper(DiaperDetails(diaperType: type)))
        }
        let events = (sleeps + feeds + diapers).map { minute, payload in
            makeEvent(
                occurredAtUtc: start.addingTimeInterval(Double(minute * 60)),
                babyId: babyId,
                timeZone: timeZone,
                payload: payload
            )
        }
        try await repository.replaceAllDataAtomically(
            babies: [profile], events: events, careItems: [], careEntries: [], preferences: preferences
        )
    }

    private static func seedThreeDayGap(
        repository: any EventRepository & CareRepository,
        babyId: UUID,
        now: Date,
        timeZone: TimeZone
    ) async throws {
        let profile = BabyProfile(
            id: babyId,
            nickname: "Sunce",
            birthDateIso: isoDateDaysAgo(42, from: now, in: timeZone),
            feedingMode: .combo,
            volumeUnit: .ml,
            createdAtUtc: now.addingTimeInterval(-42 * 86_400),
            updatedAtUtc: now
        )
        let prefs = UserPreferences(
            hasCompletedOnboarding: true,
            themePreference: .day,
            optionalBabyNickname: "Sunce",
            preferredLocale: .srLatn,
            activeBabyId: babyId
        )

        let fourDaysAgoSleepStart = now.addingTimeInterval(-4 * 86_400 - 3 * 3600)
        let fourDaysAgoSleepEnd = now.addingTimeInterval(-4 * 86_400 - 90 * 60)
        let fourDaysAgoFeed = now.addingTimeInterval(-4 * 86_400 - 40 * 60)
        let fourDaysAgoDiaper = now.addingTimeInterval(-4 * 86_400 - 15 * 60)

        let events: [BabyEvent] = [
            makeEvent(
                occurredAtUtc: fourDaysAgoSleepStart,
                babyId: babyId,
                timeZone: timeZone,
                payload: .sleep(SleepDetails(endedAtUtc: fourDaysAgoSleepEnd, tags: [.crib]))
            ),
            makeEvent(
                occurredAtUtc: fourDaysAgoFeed,
                babyId: babyId,
                timeZone: timeZone,
                payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 720))
            ),
            makeEvent(
                occurredAtUtc: fourDaysAgoDiaper,
                babyId: babyId,
                timeZone: timeZone,
                payload: .diaper(DiaperDetails(diaperType: .wet))
            )
        ]

        try await repository.replaceAllDataAtomically(
            babies: [profile],
            events: events,
            careItems: [],
            careEntries: [],
            preferences: prefs
        )
    }

    private static func seedRichSevenDayDataset(
        repository: any EventRepository & CareRepository,
        babyId: UUID,
        theme: ThemePreference,
        now: Date,
        timeZone: TimeZone
    ) async throws -> BabyEvent? {
        let profile = BabyProfile(
            id: babyId,
            nickname: "Sunce",
            birthDateIso: isoDateDaysAgo(42, from: now, in: timeZone),
            feedingMode: .combo,
            volumeUnit: .ml,
            createdAtUtc: now.addingTimeInterval(-42 * 86_400),
            updatedAtUtc: now
        )
        let prefs = UserPreferences(
            hasCompletedOnboarding: true,
            themePreference: theme,
            optionalBabyNickname: "Sunce",
            preferredLocale: .srLatn,
            brainInsightsEnabled: true,
            showTummyTimeOnHome: true,
            activeBabyId: babyId
        )

        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let todayStart = calendar.startOfDay(for: now)

        var events: [BabyEvent] = []

        // Historical days -6 ... -1: realistic night sleeps across midnight, daytime naps,
        // breast & bottle feeds, wet & dirty diapers with stoolNote, and tummy time.
        for dayOffset in stride(from: -6, through: -1, by: 1) {
            guard let dayStart = calendar.date(byAdding: .day, value: dayOffset, to: todayStart) else {
                continue
            }

            // Midnight-crossing night sleep starting at 21:30 on `dayOffset` and ending 05:45 next morning
            let nightStart = dayStart.addingTimeInterval(21 * 3600 + 30 * 60)
            let nightEnd = min(dayStart.addingTimeInterval(29 * 3600 + 45 * 60), now.addingTimeInterval(-600))
            if nightEnd > nightStart {
                events.append(
                    makeEvent(
                        occurredAtUtc: nightStart,
                        babyId: babyId,
                        timeZone: timeZone,
                        payload: .sleep(SleepDetails(endedAtUtc: nightEnd, tags: [.crib]))
                    )
                )
            }

            // Morning nap (10:15 - 11:25)
            let nap1Start = dayStart.addingTimeInterval(10 * 3600 + 15 * 60)
            let nap1End = dayStart.addingTimeInterval(11 * 3600 + 25 * 60)
            events.append(
                makeEvent(
                    occurredAtUtc: nap1Start,
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .sleep(
                        SleepDetails(
                            endedAtUtc: nap1End,
                            tags: dayOffset % 2 == 0 ? [.contact] : [.stroller, .activeTwitchy]
                        )
                    )
                )
            )

            // Afternoon nap (14:20 - 15:30)
            let nap2Start = dayStart.addingTimeInterval(14 * 3600 + 20 * 60)
            let nap2End = dayStart.addingTimeInterval(15 * 3600 + 30 * 60)
            events.append(
                makeEvent(
                    occurredAtUtc: nap2Start,
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .sleep(SleepDetails(endedAtUtc: nap2End, tags: [.crib]))
                )
            )

            // Breastfeed morning (07:30)
            events.append(
                makeEvent(
                    occurredAtUtc: dayStart.addingTimeInterval(7 * 3600 + 30 * 60),
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .feed(
                        FeedDetails(
                            method: .breast,
                            breastSide: .both,
                            leftDurationSeconds: 540,
                            rightDurationSeconds: 480,
                            endedAtUtc: dayStart.addingTimeInterval(7 * 3600 + 47 * 60)
                        )
                    )
                )
            )

            // Bottle feed midday (12:15)
            events.append(
                makeEvent(
                    occurredAtUtc: dayStart.addingTimeInterval(12 * 3600 + 15 * 60),
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .feed(
                        FeedDetails(
                            method: .bottle,
                            bottleContent: dayOffset % 2 == 0 ? .breastMilk : .formula,
                            volumeMl: 95
                        )
                    )
                )
            )

            // Breastfeed evening (18:45)
            events.append(
                makeEvent(
                    occurredAtUtc: dayStart.addingTimeInterval(18 * 3600 + 45 * 60),
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .feed(
                        FeedDetails(
                            method: .breast,
                            breastSide: dayOffset % 2 == 0 ? .left : .right,
                            leftDurationSeconds: dayOffset % 2 == 0 ? 600 : nil,
                            rightDurationSeconds: dayOffset % 2 == 0 ? nil : 660
                        )
                    )
                )
            )

            // Diapers
            events.append(
                makeEvent(
                    occurredAtUtc: dayStart.addingTimeInterval(8 * 3600 + 5 * 60),
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .diaper(DiaperDetails(diaperType: .wet))
                )
            )
            events.append(
                makeEvent(
                    occurredAtUtc: dayStart.addingTimeInterval(16 * 3600 + 10 * 60),
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .diaper(
                        DiaperDetails(
                            diaperType: .both,
                            stoolNote: dayOffset % 2 == 0 ? .mustard : .seedy
                        )
                    )
                )
            )

            // Tummy time
            events.append(
                makeEvent(
                    occurredAtUtc: dayStart.addingTimeInterval(13 * 3600 + 15 * 60),
                    babyId: babyId,
                    timeZone: timeZone,
                    payload: .tummyTime(TummyTimeDetails(durationMinutes: 5))
                )
            )
        }

        // Today events anchored safely before `now` so timestamps are valid at any hour of day
        let todaySleepStart = now.addingTimeInterval(-3 * 3600 - 15 * 60)
        let todaySleepEnd = now.addingTimeInterval(-2 * 3600)
        events.append(
            makeEvent(
                occurredAtUtc: todaySleepStart,
                babyId: babyId,
                timeZone: timeZone,
                payload: .sleep(SleepDetails(endedAtUtc: todaySleepEnd, tags: [.crib], note: "Mirno spavanje"))
            )
        )

        let todayTummy = makeEvent(
            occurredAtUtc: now.addingTimeInterval(-95 * 60),
            babyId: babyId,
            timeZone: timeZone,
            payload: .tummyTime(TummyTimeDetails(durationMinutes: 6))
        )
        events.append(todayTummy)

        let todayDiaper = makeEvent(
            occurredAtUtc: now.addingTimeInterval(-65 * 60),
            babyId: babyId,
            timeZone: timeZone,
            payload: .diaper(DiaperDetails(diaperType: .both, stoolNote: .mustard))
        )
        events.append(todayDiaper)

        let latestFeed = makeEvent(
            occurredAtUtc: now.addingTimeInterval(-25 * 60),
            babyId: babyId,
            timeZone: timeZone,
            payload: .feed(
                FeedDetails(
                    method: .breast,
                    breastSide: .right,
                    rightDurationSeconds: 600,
                    endedAtUtc: now.addingTimeInterval(-15 * 60)
                )
            )
        )
        events.append(latestFeed)

        // Private Dnevna nega items & entries
        let vitaminDId = UUID(uuid: (0xC1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1))
        let creamId = UUID(uuid: (0xC1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2))

        let careItems: [CareItem] = [
            CareItem(
                id: vitaminDId,
                babyId: babyId,
                name: "Vitamin D",
                category: .supplement,
                actionVerb: .giving,
                pediatricianNote: nil,
                isPinned: true,
                isArchived: false,
                templateKey: .vitaminD,
                createdAtUtc: now.addingTimeInterval(-7 * 86_400),
                updatedAtUtc: now.addingTimeInterval(-7 * 86_400)
            ),
            CareItem(
                id: creamId,
                babyId: babyId,
                name: "Pelenska krema",
                category: .skinCare,
                actionVerb: .applying,
                pediatricianNote: nil,
                isPinned: true,
                isArchived: false,
                templateKey: .diaperCream,
                createdAtUtc: now.addingTimeInterval(-7 * 86_400),
                updatedAtUtc: now.addingTimeInterval(-7 * 86_400)
            )
        ]

        let careEntries: [CareEntry] = [
            CareEntry(
                babyId: babyId,
                itemId: vitaminDId,
                itemNameSnapshot: "Vitamin D",
                categorySnapshot: .supplement,
                actionVerb: .giving,
                recordedAtUtc: now.addingTimeInterval(-3 * 3600),
                enteredTimeZoneId: timeZone.identifier,
                enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: now.addingTimeInterval(-3 * 3600)),
                loggedByName: "Mama",
                createdAtUtc: now.addingTimeInterval(-3 * 3600),
                updatedAtUtc: now.addingTimeInterval(-3 * 3600)
            ),
            CareEntry(
                babyId: babyId,
                itemId: creamId,
                itemNameSnapshot: "Pelenska krema",
                categorySnapshot: .skinCare,
                actionVerb: .applying,
                recordedAtUtc: now.addingTimeInterval(-70 * 60),
                enteredTimeZoneId: timeZone.identifier,
                enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: now.addingTimeInterval(-70 * 60)),
                loggedByName: "Mama",
                createdAtUtc: now.addingTimeInterval(-70 * 60),
                updatedAtUtc: now.addingTimeInterval(-70 * 60)
            )
        ]

        try await repository.replaceAllDataAtomically(
            babies: [profile],
            events: events,
            careItems: careItems,
            careEntries: careEntries,
            preferences: prefs
        )

        return latestFeed
    }

    private static func makeEvent(
        occurredAtUtc: Date,
        babyId: UUID,
        timeZone: TimeZone,
        payload: EventPayload
    ) -> BabyEvent {
        BabyEvent(
            id: UUID(),
            babyId: babyId,
            occurredAtUtc: occurredAtUtc,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurredAtUtc),
            payload: payload,
            createdAtUtc: occurredAtUtc,
            updatedAtUtc: occurredAtUtc
        )
    }

    private static func isoDateDaysAgo(_ days: Int, from now: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let target = calendar.date(byAdding: .day, value: -days, to: now) ?? now
        let comps = calendar.dateComponents([.year, .month, .day], from: target)
        return String(
            format: "%04d-%02d-%02d",
            comps.year ?? 2026,
            comps.month ?? 1,
            comps.day ?? 1
        )
    }
}
#endif
