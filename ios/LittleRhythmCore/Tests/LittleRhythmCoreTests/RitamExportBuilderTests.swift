import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("WOW-001 — RitamExportBuilder Privacy Vault & Formatting")
struct RitamExportBuilderTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func makeDay(
        dateKey: String = "2026-11-27",
        year: Int = 2026,
        month: Int = 11,
        day: Int = 27,
        hasAnyRecords: Bool = true
    ) throws -> RhythmDaySummary {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = belgrade
        let date = try #require(cal.date(from: DateComponents(year: year, month: month, day: day, hour: 12)))
        return RhythmDaySummary(
            dateKey: dateKey,
            date: date,
            dayIndex: 0,
            sleepArcs: hasAnyRecords
                ? [RhythmSleepArc(startMinuteOfDay: 60, endMinuteOfDay: 300, isNight: true, isActive: false)]
                : [],
            feedPoints: hasAnyRecords
                ? [RhythmFeedPoint(minuteOfDay: 330, method: .breast, occurredAtUtc: date)]
                : [],
            daySleepMinutes: hasAnyRecords ? 90 : 0,
            nightSleepMinutes: hasAnyRecords ? 490 : 0,
            daySleepHours: hasAnyRecords ? 1.5 : 0,
            nightSleepHours: hasAnyRecords ? 8.17 : 0,
            totalSleepHours: hasAnyRecords ? 9.67 : 0,
            feedCount: hasAnyRecords ? 4 : 0,
            bottleVolumeMl: 0,
            wetDiapers: hasAnyRecords ? 5 : 0,
            dirtyDiapers: 0,
            totalDiapers: hasAnyRecords ? 5 : 0,
            tummyTimeMinutes: 10,
            tummyTimeCount: 1,
            hasAnyRecords: hasAnyRecords
        )
    }

    @Test("Sticker forces nickname nil, defaults counts nil, and computes world day as of day.date")
    func stickerAnonymityAndSelectedDayAge() throws {
        let day = try makeDay(dateKey: "2026-11-20", year: 2026, month: 11, day: 20)
        let profile = BabyProfile(nickname: "Malo Sunce", birthDateIso: "2026-11-07")

        let stickerOpts = RitamExportOptions(
            format: .sticker,
            theme: .night,
            includeCounts: false,
            includeNickname: true
        )
        let payload = RitamExportBuilder.build(
            day: day,
            babyProfile: profile,
            timeZone: belgrade,
            locale: .srLatn,
            options: stickerOpts
        )

        #expect(payload.displayHeader == nil)
        #expect(payload.countsLine == nil)
        #expect(payload.headlineLine == "Dan 14 na ovom svetu")
        #expect(payload.watermarkText == "mali ritam")
        #expect(payload.solarWindow != nil)
        #expect(payload.sleepArcs.count == 1)
        #expect(payload.feedPoints.count == 1)

        let combined = [payload.headlineLine, payload.countsLine, payload.displayHeader, payload.watermarkText]
            .compactMap { $0 }
            .joined(separator: " ")
        #expect(!combined.contains("Malo Sunce"))
        #expect(!combined.contains("2026-11-07"))
        #expect(!combined.contains("Belgrade"))
    }

    @Test("Postcard includes counts by default and exposes nickname only when explicitly opted in")
    func postcardCountsAndNicknameOptIn() throws {
        let day = try makeDay()
        let profile = BabyProfile(nickname: "Luka", birthDateIso: "2026-11-14")

        let defaultOpts = RitamExportOptions.defaultOptions(for: .postcard, theme: .day)
        let defaultPayload = RitamExportBuilder.build(
            day: day,
            babyProfile: profile,
            timeZone: belgrade,
            locale: .en,
            options: defaultOpts
        )
        #expect(defaultPayload.displayHeader == nil)
        #expect(defaultPayload.countsLine == "4 feeds · 9 h 40 min sleep")
        #expect(defaultPayload.headlineLine == "Day 14 in this world")
        #expect(defaultPayload.watermarkText == "little rhythm")

        var withNickname = defaultOpts
        withNickname.includeNickname = true
        let optedInPayload = RitamExportBuilder.build(
            day: day,
            babyProfile: profile,
            timeZone: belgrade,
            locale: .srLatn,
            options: withNickname
        )
        #expect(optedInPayload.displayHeader == "Luka")
        #expect(optedInPayload.countsLine == "4 podoja · 9 h 40 min sna")
    }

    @Test("Empty day produces nil countsLine and preserves hasAnyRecords == false")
    func emptyDayPayload() throws {
        let emptyDay = try makeDay(hasAnyRecords: false)
        let profile = BabyProfile(nickname: "Luka", birthDateIso: nil)
        let opts = RitamExportOptions.defaultOptions(for: .postcard, theme: .night)
        let payload = RitamExportBuilder.build(
            day: emptyDay,
            babyProfile: profile,
            timeZone: belgrade,
            locale: .srLatn,
            options: opts
        )
        #expect(!payload.hasAnyRecords)
        #expect(payload.countsLine == nil)
        #expect(payload.headlineLine == nil)
        #expect(payload.displayHeader == nil)
    }

    @Test("Selected-day text snapshot preserves day events when bounded by day end")
    func selectedDayTextSnapshotBounds() throws {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = belgrade
        let dayMidday = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 20, hour: 12, minute: 0)
        let dayStart = cal.startOfDay(for: dayMidday)
        let dayEnd = try #require(cal.date(byAdding: .day, value: 1, to: dayStart))

        let feedEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: dayStart.addingTimeInterval(10 * 3600),
            payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )
        let sleepStart = dayStart.addingTimeInterval(13 * 3600)
        let sleepEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: sleepStart,
            payload: .sleep(SleepDetails(endedAtUtc: sleepStart.addingTimeInterval(5_400)))
        )

        #expect(!FamilyPostcardSnapshot.build(events: [feedEvent, sleepEvent], now: dayStart).hasAnyRecords)
        let daySnap = FamilyPostcardSnapshot.build(events: [feedEvent, sleepEvent], now: dayEnd)
        #expect(daySnap.hasAnyRecords)
        #expect(daySnap.feedCount24h == 1)
        #expect(daySnap.totalSleepSeconds24h == 5_400)

        let text = FamilyPostcardFormatter.format(snapshot: daySnap, locale: .srLatn)
        #expect(text.contains("1 zabeleženo hranjenje"))
        #expect(text.contains("zabeleženo 1 sat i 30 minuta sna"))
    }
}
