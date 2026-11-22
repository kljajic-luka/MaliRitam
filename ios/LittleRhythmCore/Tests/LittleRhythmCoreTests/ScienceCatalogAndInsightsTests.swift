import Foundation
import Testing
@testable import LittleRhythmCore

@Suite("ScienceCatalog & Copy Audit")
struct ScienceCatalogAndInsightsTests {
    @Test("All 5 peer-reviewed articles, 5 Blumberg decoder items, rules, and red flags have full bilingual parity")
    func bilingualParityAcrossCatalog() {
        #expect(ScienceCatalog.articles.count == 5)
        let ids = Set(ScienceCatalog.articles.map(\.id))
        #expect(ids == Set(ScienceArticleID.allCases))

        for article in ScienceCatalog.articles {
            #expect(!article.titleSr.isEmpty && !article.titleEn.isEmpty)
            #expect(!article.attributionSr.isEmpty && !article.attributionEn.isEmpty)
            #expect(!article.summarySr.isEmpty && !article.summaryEn.isEmpty)
            #expect(!article.paragraphsSr.isEmpty && !article.paragraphsEn.isEmpty)
            #expect(!article.takeawaySr.isEmpty && !article.takeawayEn.isEmpty)
        }

        let safeSleep = ScienceCatalog.article(for: .safeSleep)
        let urls = safeSleep.externalLinks.map(\.url)
        #expect(urls.contains("https://www.halobeba.rs/"))
        #expect(urls.contains("https://www.aap.org/"))

        #expect(ScienceCatalog.blumbergDecoderItems.count == 5)
        for item in ScienceCatalog.blumbergDecoderItems {
            #expect(!item.labelSr.isEmpty && !item.labelEn.isEmpty)
            #expect(!item.calmSummarySr.isEmpty && !item.calmSummaryEn.isEmpty)
            #expect(!item.explanationSr.isEmpty && !item.explanationEn.isEmpty)
            #expect(!item.whenToCheckSr.isEmpty && !item.whenToCheckEn.isEmpty)
        }

        #expect(ScienceCatalog.safeSleepRules.count == 3)
        #expect(ScienceCatalog.redFlagItems.count == 4)
    }

    @Test("DevelopmentalStage resolves month1, circadianBridge, steadyRhythm and manual override")
    func developmentalStageResolution() {
        let tz = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 12, minute: 0)

        #expect(RhythmEngine.developmentalStage(birthDateIso: "2026-11-01", manualStage: nil, now: now, timeZone: tz) == .month1)
        #expect(RhythmEngine.developmentalStage(birthDateIso: "2026-08-01", manualStage: nil, now: now, timeZone: tz) == .circadianBridge)
        #expect(RhythmEngine.developmentalStage(birthDateIso: "2026-03-01", manualStage: nil, now: now, timeZone: tz) == .steadyRhythm)
        #expect(RhythmEngine.developmentalStage(birthDateIso: "2026-11-01", manualStage: .steadyRhythm, now: now, timeZone: tz) == .steadyRhythm)
    }

    @Test("selectContextualInsights deterministically prioritizes active sleep, cluster feeds, short naps, and night hours")
    func contextualInsightsSelection() {
        let tz = SyntheticFixtures.belgradeTZ
        let dayNow = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 14, minute: 0)
        let activeSleep = ActiveSleepDraft(
            startedAtUtc: dayNow.addingTimeInterval(-600),
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: dayNow
        )

        let sleepInsights = ScienceCatalog.selectContextualInsights(
            events: [],
            activeSleep: activeSleep,
            activeFeed: nil,
            now: dayNow,
            timeZone: tz
        )
        #expect(sleepInsights.first?.articleId == .blumberg)
        #expect(sleepInsights.count == 5)

        let f1 = SyntheticFixtures.makeEvent(occurredAtUtc: dayNow.addingTimeInterval(-45 * 60), timeZone: tz, payload: .feed(FeedDetails()))
        let f2 = SyntheticFixtures.makeEvent(occurredAtUtc: dayNow.addingTimeInterval(-10 * 60), timeZone: tz, payload: .feed(FeedDetails()))
        let clusterInsights = ScienceCatalog.selectContextualInsights(
            events: [f1, f2],
            activeSleep: nil,
            activeFeed: nil,
            now: dayNow,
            timeZone: tz
        )
        #expect(clusterInsights.first?.articleId == .lampl)

        let n1 = SyntheticFixtures.makeEvent(occurredAtUtc: dayNow.addingTimeInterval(-8 * 3600), timeZone: tz, payload: .sleep(SleepDetails(endedAtUtc: dayNow.addingTimeInterval(-7.5 * 3600))))
        let n2 = SyntheticFixtures.makeEvent(occurredAtUtc: dayNow.addingTimeInterval(-5 * 3600), timeZone: tz, payload: .sleep(SleepDetails(endedAtUtc: dayNow.addingTimeInterval(-4.5 * 3600))))
        let n3 = SyntheticFixtures.makeEvent(occurredAtUtc: dayNow.addingTimeInterval(-2 * 3600), timeZone: tz, payload: .sleep(SleepDetails(endedAtUtc: dayNow.addingTimeInterval(-1.5 * 3600))))
        let napInsights = ScienceCatalog.selectContextualInsights(
            events: [n1, n2, n3],
            activeSleep: nil,
            activeFeed: nil,
            now: dayNow,
            timeZone: tz
        )
        #expect(napInsights.first?.articleId == .spencer)

        let nightNow = SyntheticFixtures.date(in: tz, year: 2026, month: 11, day: 21, hour: 22, minute: 30)
        let nightInsights = ScienceCatalog.selectContextualInsights(
            events: [],
            activeSleep: nil,
            activeFeed: nil,
            now: nightNow,
            timeZone: tz
        )
        #expect(nightInsights.first?.articleId == .fenton)

        let babyA = UUID()
        let babyB = UUID()
        let babyBSleep = ActiveSleepDraft(
            babyId: babyB,
            startedAtUtc: dayNow.addingTimeInterval(-600),
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: dayNow
        )
        let babyBFeed = ActiveFeedDraft(
            babyId: babyB,
            startedAtUtc: dayNow.addingTimeInterval(-300),
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: dayNow
        )
        let feedOccurred = dayNow.addingTimeInterval(-20 * 60)
        let babyAFeedEvent = BabyEvent(
            babyId: babyA,
            occurredAtUtc: feedOccurred,
            enteredTimeZoneId: tz.identifier,
            enteredUtcOffsetSeconds: tz.secondsFromGMT(for: feedOccurred),
            payload: .feed(FeedDetails()),
            createdAtUtc: feedOccurred,
            updatedAtUtc: feedOccurred
        )
        let babyAInsights = ScienceCatalog.selectContextualInsights(
            events: [babyAFeedEvent],
            activeSleep: babyBSleep,
            activeFeed: babyBFeed,
            now: dayNow,
            timeZone: tz,
            babyId: babyA
        )
        // Must ignore babyB's activeSleep (.blumberg) and activeFeed (would push recentFeedsCount to 2 -> .lampl)
        #expect(babyAInsights.first?.articleId == .fenton)
    }

    @Test("Zero forbidden clinical, gendered, guilt, or Netflix branding strings in ScienceCatalog & MomSupportCatalog")
    func forbiddenCopyAudit() {
        let forbiddenWords: Set<String> = [
            "spavao", "spavala", "jeo", "jela", "dečak", "devojčica",
            "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
            "dobio", "dobila", "hidratacija", "doza", "terapija",
            "dijagnoza", "lek", "hydrated", "he", "she", "his", "her",
            "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
            "streak", "niz", "obavezno", "cilj", "netflix", "babies"
        ]
        let forbiddenPhrases = [
            "sve je u redu", "siguran dokaz", "dovoljno mleka",
            "dovoljno sna", "odlično napreduje", "zdrav ritam",
            "preporučena strana", "prozor budnosti", "trening sna",
            "moraš danas", "enough milk", "all is well", "healthy rhythm",
            "dokumentarac"
        ]

        var allStrings: [String] = []
        for a in ScienceCatalog.articles {
            allStrings.append(contentsOf: [a.titleSr, a.titleEn, a.attributionSr, a.attributionEn, a.summarySr, a.summaryEn, a.takeawaySr, a.takeawayEn])
            allStrings.append(contentsOf: a.paragraphsSr)
            allStrings.append(contentsOf: a.paragraphsEn)
        }
        for d in ScienceCatalog.blumbergDecoderItems {
            allStrings.append(contentsOf: [d.labelSr, d.labelEn, d.calmSummarySr, d.calmSummaryEn, d.explanationSr, d.explanationEn, d.whenToCheckSr, d.whenToCheckEn])
        }
        for r in ScienceCatalog.safeSleepRules {
            allStrings.append(contentsOf: [r.titleSr, r.titleEn, r.detailSr, r.detailEn])
        }
        for rf in ScienceCatalog.redFlagItems {
            allStrings.append(contentsOf: [rf.titleSr, rf.titleEn, rf.detailSr, rf.detailEn])
        }
        for i in ScienceCatalog.allMicroInsights {
            allStrings.append(contentsOf: [i.contextBadgeSr, i.contextBadgeEn, i.titleSr, i.titleEn, i.bodySr, i.bodyEn])
        }
        for n in MomSupportCatalog.allNotes {
            allStrings.append(contentsOf: [n.textSr, n.textEn])
        }

        let joinedSr = allStrings.joined(separator: " ")
        for ch in ["č", "ć", "š", "ž", "đ"] {
            #expect(joinedSr.lowercased().contains(ch))
        }

        for text in allStrings {
            let lower = text.lowercased()
            let withoutNegatedMust = lower.replacingOccurrences(of: "ne moraš", with: "")
            let words = Set(withoutNegatedMust.split { !$0.isLetter }.map(String.init))
            #expect(!words.contains("moraš"))
            for word in forbiddenWords {
                #expect(!words.contains(word), "Forbidden word '\(word)' in: \(text)")
            }
            for phrase in forbiddenPhrases {
                #expect(!lower.contains(phrase), "Forbidden phrase '\(phrase)' in: \(text)")
            }
        }
    }
}
