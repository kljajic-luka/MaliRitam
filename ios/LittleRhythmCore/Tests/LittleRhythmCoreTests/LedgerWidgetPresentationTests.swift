import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Ledger widget: Tinted, StandBy and 'Od hranjenja' hero (ADR-034, R8)")
struct LedgerWidgetPresentationTests {
    private let zone = SyntheticFixtures.belgradeTZ

    private func local(_ year: Int, _ month: Int, _ day: Int, _ hour: Int, _ minute: Int = 0) throws -> Date {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = zone
        let parts = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(cal.date(from: parts))
    }

    @Test("Full colour shows the colour hedgehog and category tints")
    func fullColor() {
        let result = LedgerWidgetPresentation.resolve(surface: .fullColor, showsContainerBackground: true)
        #expect(result == LedgerWidgetPresentation(mascot: .color, usesCategoryTints: true, isStandBy: false))
    }

    @Test("Tinted / Clear and vibrant use the silhouette, never tints or the colour art")
    func tintedAndVibrantUseSilhouette() {
        for surface in [LedgerWidgetSurface.accented, .vibrant] {
            let result = LedgerWidgetPresentation.resolve(surface: surface, showsContainerBackground: true)
            #expect(result.mascot == .silhouette)
            #expect(result.usesCategoryTints == false)
            #expect(result.isStandBy == false)
        }
    }

    @Test("StandBy (no container background) hides the hedgehog in every mode, incl. night red")
    func standByHidesMascot() {
        for surface in [LedgerWidgetSurface.fullColor, .accented, .vibrant] {
            let result = LedgerWidgetPresentation.resolve(surface: surface, showsContainerBackground: false)
            #expect(result.mascot == nil)
            #expect(result.isStandBy)
            #expect(result.usesCategoryTints == false)
        }
    }

    @Test("Hero: compact elapsed time and clock, both languages")
    func heroElapsed() throws {
        let feed = try local(2026, 12, 1, 13, 20)
        let now = try local(2026, 12, 1, 15, 30)
        let serbian = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: feed, now: now, timeZone: zone, locale: .srLatn)
        #expect(serbian.elapsedText == "2 h 10 min" && serbian.detailText == "u 13:20")
        #expect(serbian.accessibilityLabel(locale: .srLatn) == "Od hranjenja, 2 sata i 10 minuta, u 13:20")
        let english = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: feed, now: now, timeZone: zone, locale: .en)
        #expect(english.elapsedText == "2 h 10 min" && english.detailText == "at 13:20")
        #expect(english.accessibilityLabel(locale: .en) == "Since last feed, 2 hr 10 min, at 13:20")
        #expect(LedgerWidgetHero.title(locale: .en) == "Since last feed")
    }

    @Test("Hero: just logged, clock skew and the midnight bridge")
    func heroEdges() throws {
        let feed = try local(2026, 12, 1, 23, 50)
        let justNow = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: feed, now: feed, timeZone: zone, locale: .srLatn)
        #expect(justNow.elapsedText == "< 1 min")
        #expect(justNow.accessibilityLabel(locale: .srLatn) == "Od hranjenja, manje od minuta, u 23:50")
        let skewed = LedgerWidgetHero.sinceLastFeed(
            lastFeedUtc: feed, now: feed.addingTimeInterval(-120), timeZone: zone, locale: .srLatn
        )
        #expect(skewed.elapsedText == "< 1 min")
        let afterMidnight = try local(2026, 12, 2, 0, 35)
        let bridged = LedgerWidgetHero.sinceLastFeed(
            lastFeedUtc: feed, now: afterMidnight, timeZone: zone, locale: .srLatn
        )
        #expect(bridged.elapsedText == "45 min" && bridged.detailText == "u 23:50")
        #expect(bridged.spokenElapsedText == "45 minuta")
    }

    @Test("Hero: 24 h or more shows the day and clock instead of a big number")
    func heroCap() throws {
        let feed = try local(2026, 12, 1, 8, 5)
        let now = feed.addingTimeInterval(LedgerWidgetHero.elapsedCapSeconds)
        let hero = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: feed, now: now, timeZone: zone, locale: .srLatn)
        #expect(hero == LedgerWidgetHero(elapsedText: nil, detailText: "Juče · 08:05"))
        #expect(hero.accessibilityLabel(locale: .srLatn) == "Od hranjenja, Juče · 08:05")
    }

    @Test("Hero: empty state is calm and factual")
    func heroEmpty() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let serbian = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: nil, now: now, timeZone: zone, locale: .srLatn)
        #expect(serbian == LedgerWidgetHero(elapsedText: nil, detailText: "Još nema hranjenja"))
        let english = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: nil, now: now, timeZone: zone, locale: .en)
        #expect(english.detailText == "No feed yet")
    }

    @Test("Schedule: now, then whole minutes for an hour")
    func schedule() {
        let now = Date(timeIntervalSinceReferenceDate: 600 * 60 + 25)
        let dates = LedgerWidgetSchedule.entryDates(from: now)
        #expect(dates.count == LedgerWidgetSchedule.horizonMinutes + 1)
        #expect(dates.first == now)
        #expect(dates[1] == Date(timeIntervalSinceReferenceDate: 601 * 60))
        #expect(dates.last == Date(timeIntervalSinceReferenceDate: 660 * 60))
        #expect(zip(dates, dates.dropFirst()).allSatisfy { $0 < $1 })
    }
}
