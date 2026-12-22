import Foundation
import LittleRhythmCore
import Testing

@Suite("PremiumPolishSession2Tests")
struct PremiumPolishSession2Tests {
    private let belgradeTZ = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    @Test("UserPreferences decodes hasSeenFeedPadHint cleanly for legacy and new payloads")
    func userPreferencesFeedPadHintDecoding() throws {
        let legacyCompletedJSON = Data(#"{"hasCompletedOnboarding":true,"preferredLocale":"sr-Latn"}"#.utf8)
        let decodedLegacyCompleted = try JSONDecoder().decode(UserPreferences.self, from: legacyCompletedJSON)
        #expect(decodedLegacyCompleted.hasCompletedOnboarding == true)
        #expect(decodedLegacyCompleted.hasSeenFeedPadHint == true)

        let legacyIncompleteJSON = Data(#"{"hasCompletedOnboarding":false,"preferredLocale":"en"}"#.utf8)
        let decodedLegacyIncomplete = try JSONDecoder().decode(UserPreferences.self, from: legacyIncompleteJSON)
        #expect(decodedLegacyIncomplete.hasCompletedOnboarding == false)
        #expect(decodedLegacyIncomplete.hasSeenFeedPadHint == false)

        let explicitFalseJSON = Data(#"{"hasCompletedOnboarding":true,"hasSeenFeedPadHint":false}"#.utf8)
        let decodedExplicitFalse = try JSONDecoder().decode(UserPreferences.self, from: explicitFalseJSON)
        #expect(decodedExplicitFalse.hasCompletedOnboarding == true)
        #expect(decodedExplicitFalse.hasSeenFeedPadHint == false)

        let encoded = try JSONEncoder().encode(
            UserPreferences(hasCompletedOnboarding: true, hasSeenFeedPadHint: true)
        )
        let roundTripped = try JSONDecoder().decode(UserPreferences.self, from: encoded)
        #expect(roundTripped.hasSeenFeedPadHint == true)
    }

    private func makeEvent(
        at date: Date,
        payload: EventPayload,
        deletedAt: Date? = nil
    ) -> BabyEvent {
        BabyEvent(
            occurredAtUtc: date,
            enteredTimeZoneId: "Europe/Belgrade",
            enteredUtcOffsetSeconds: 3600,
            payload: payload,
            createdAtUtc: date,
            updatedAtUtc: date,
            deletedAtUtc: deletedAt
        )
    }

    private func makeCareEntry(at date: Date, deletedAt: Date? = nil) -> CareEntry {
        CareEntry(
            itemId: UUID(),
            itemNameSnapshot: "Vitamin D",
            actionVerb: .giving,
            recordedAtUtc: date,
            enteredTimeZoneId: "Europe/Belgrade",
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: date,
            updatedAtUtc: date,
            deletedAtUtc: deletedAt
        )
    }

    @Test("HistoryDayFacts builds facts-only bilingual summaries and ignores deleted records")
    func historyDayFactsSummaryFormatting() {
        let base = Date(timeIntervalSince1970: 1_795_900_000)
        let feed1 = makeEvent(at: base, payload: .feed(FeedDetails(method: .breast, breastSide: .left)))
        let feed2 = makeEvent(
            at: base.addingTimeInterval(3600),
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 90))
        )
        let deletedFeed = makeEvent(
            at: base.addingTimeInterval(7200),
            payload: .feed(FeedDetails(method: .breast, breastSide: .right)),
            deletedAt: base.addingTimeInterval(7300)
        )
        let diaper = makeEvent(
            at: base.addingTimeInterval(1800),
            payload: .diaper(DiaperDetails(diaperType: .wet))
        )
        let sleep = makeEvent(
            at: base.addingTimeInterval(4000),
            payload: .sleep(SleepDetails(endedAtUtc: base.addingTimeInterval(4000 + 5400)))
        )

        let facts = HistoryDayFacts.compute(
            events: [feed1, feed2, deletedFeed, diaper, sleep],
            careEntries: []
        )

        #expect(facts.feedCount == 2)
        #expect(facts.diaperCount == 1)
        #expect(facts.sleepSeconds == 5400)
        #expect(facts.careCount == 0)
        #expect(facts.formattedSummary(locale: AppLocale.srLatn) == "2 hranjenja · 1 pelena · 1 h 30 min sna")
        #expect(facts.formattedSummary(locale: AppLocale.en) == "2 feeds · 1 diaper · 1 h 30 min sleep")

        let emptyFacts = HistoryDayFacts.compute(events: [deletedFeed], careEntries: [])
        #expect(emptyFacts.isEmpty)
        #expect(emptyFacts.formattedSummary(locale: AppLocale.srLatn) == nil)
        #expect(emptyFacts.formattedSummary(locale: AppLocale.en) == nil)
    }

    @Test("HistoryDayFacts labels tummy time and counts active local care entries while ignoring deleted ones")
    func historyDayFactsTummyTimeAndCareEntries() {
        let base = Date(timeIntervalSince1970: 1_795_900_000)
        let tummy = makeEvent(at: base, payload: .tummyTime(TummyTimeDetails(durationMinutes: 15)))
        let activeCare = makeCareEntry(at: base.addingTimeInterval(900))
        let deletedCare = makeCareEntry(
            at: base.addingTimeInterval(1200),
            deletedAt: base.addingTimeInterval(1300)
        )

        let facts = HistoryDayFacts.compute(events: [tummy], careEntries: [activeCare, deletedCare])
        #expect(facts.tummyTimeMinutes == 15)
        #expect(facts.careCount == 1)
        #expect(facts.formattedSummary(locale: AppLocale.srLatn) == "15 min na stomaku · 1 unos nege")
        #expect(facts.formattedSummary(locale: AppLocale.en) == "15 min tummy · 1 care note")
    }

    @Test("HistoryDayGapBuilder inserts empty days within recent window without fabricating pre-install days")
    func historyDayGapExpansion() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgradeTZ
        let now = try #require(
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 14, minute: 0))
        )

        #expect(HistoryDayGapBuilder.expandDayKeys(loggedDateKeys: [], now: now, timeZone: belgradeTZ).isEmpty)

        let todayOnly = HistoryDayGapBuilder.expandDayKeys(
            loggedDateKeys: ["2026-11-28"],
            now: now,
            timeZone: belgradeTZ
        )
        #expect(todayOnly == ["2026-11-28"])

        let withGap = HistoryDayGapBuilder.expandDayKeys(
            loggedDateKeys: ["2026-11-28", "2026-11-25"],
            now: now,
            timeZone: belgradeTZ
        )
        #expect(withGap == ["2026-11-28", "2026-11-27", "2026-11-26", "2026-11-25"])

        let withOlderHistory = HistoryDayGapBuilder.expandDayKeys(
            loggedDateKeys: ["2026-11-27", "2026-11-10"],
            now: now,
            timeZone: belgradeTZ,
            maxWindowDays: 4
        )
        #expect(
            withOlderHistory == [
                "2026-11-28",
                "2026-11-27",
                "2026-11-26",
                "2026-11-25",
                "2026-11-10",
            ]
        )
    }

    @Test("ScienceArticleAgeTag provides non-empty neutral bilingual tags for every Nauka article")
    func scienceArticleAgeTagsCoverAllArticles() {
        #expect(ScienceCatalog.articles.count == 5)
        for article in ScienceCatalog.articles {
            let srTag = ScienceArticleAgeTag.label(for: article.id, locale: .srLatn)
            let enTag = ScienceArticleAgeTag.label(for: article.id, locale: .en)
            #expect(!srTag.isEmpty)
            #expect(!enTag.isEmpty)
            #expect(srTag.contains("mes."))
            #expect(enTag.contains("mo"))
        }
    }
}
