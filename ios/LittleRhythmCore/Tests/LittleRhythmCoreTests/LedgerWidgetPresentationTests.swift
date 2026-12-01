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

    private func stamp(_ date: Date?, _ now: Date, _ locale: AppLocale = .srLatn) -> String {
        LedgerWidgetStamp.stamp(date, now: now, timeZone: zone, locale: locale)
    }

    private func sleep(_ start: Date?, _ end: Date?, _ now: Date, _ locale: AppLocale = .srLatn) -> String {
        LedgerWidgetStamp.sleep(start: start, end: end, now: now, timeZone: zone, locale: locale)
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

    @Test("Stamps: today, yesterday, and calendar days (not hours) from two days back")
    func stamps() throws {
        let now = try local(2026, 12, 3, 0, 10)
        #expect(stamp(try local(2026, 12, 3, 0, 5), now) == "00:05")
        #expect(stamp(try local(2026, 12, 2, 13, 20), now) == "Juče · 13:20")
        #expect(stamp(try local(2026, 12, 2, 13, 20), now, .en) == "Yesterday · 13:20")
        // 24 h 20 min ago but two calendar days back: "pre 2 dana", never "pre 24 sata i 20 min".
        #expect(stamp(try local(2026, 12, 1, 23, 50), now) == "pre 2 dana")
        #expect(stamp(try local(2026, 12, 1, 23, 50), now, .en) == "2 days ago")
        #expect(stamp(try local(2026, 11, 28, 9, 0), now) == "pre 5 dana")
        #expect(stamp(nil, now) == LedgerWidgetStamp.empty)
    }

    @Test("Sleep stamp: range today and yesterday, short day count after that")
    func sleepStamps() throws {
        let now = try local(2026, 12, 3, 9, 0)
        // Midnight-bridged night sleep ends today.
        #expect(sleep(try local(2026, 12, 2, 22, 10), try local(2026, 12, 3, 5, 40), now) == "22:10–05:40")
        #expect(sleep(try local(2026, 12, 2, 11, 40), try local(2026, 12, 2, 12, 55), now) == "Juče · 11:40–12:55")
        #expect(sleep(try local(2026, 11, 30, 11, 40), try local(2026, 11, 30, 12, 55), now, .en) == "3 days ago")
        #expect(sleep(nil, try local(2026, 12, 3, 7, 5), now) == "07:05")
        #expect(sleep(nil, nil, now) == LedgerWidgetStamp.empty)
    }

    @Test("VoiceOver never reads the empty dash")
    func spokenEmpty() {
        #expect(LedgerWidgetStamp.spoken(LedgerWidgetStamp.empty, locale: .srLatn) == "nema zapisa")
        #expect(LedgerWidgetStamp.spoken(LedgerWidgetStamp.empty, locale: .en) == "no entry")
        #expect(LedgerWidgetStamp.spoken("13:20", locale: .srLatn) == "13:20")
    }

    @Test("Hero after two calendar days uses the short day count")
    func heroOldFeed() throws {
        let feed = try local(2026, 11, 29, 8, 5)
        let now = try local(2026, 12, 1, 15, 0)
        let hero = LedgerWidgetHero.sinceLastFeed(lastFeedUtc: feed, now: now, timeZone: zone, locale: .srLatn)
        #expect(hero == LedgerWidgetHero(elapsedText: nil, detailText: "pre 2 dana"))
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
