import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Formatting, Postcard, CSV & Copy Safety")
struct FormattingAndCSVTests {
    @Test("Serbian three-form Slavic pluralization and 24 sata fix")
    func serbianThreeFormPluralization() {
        let cases: [(Int, String)] = [
            (0, "0 minuta"), (1, "1 minut"), (2, "2 minuta"), (3, "3 minuta"),
            (4, "4 minuta"), (5, "5 minuta"), (11, "11 minuta"), (12, "12 minuta"),
            (14, "14 minuta"), (21, "21 minut"), (22, "22 minuta"), (25, "25 minuta"),
        ]

        for (count, expected) in cases {
            #expect(
                SerbianFormatter.formatPlural(count: count, one: "minut", few: "minuta", many: "minuta") == expected
            )
        }

        #expect(SerbianFormatter.formatHoursCount(1, locale: .srLatn) == "1 sat")
        #expect(SerbianFormatter.formatHoursCount(2, locale: .srLatn) == "2 sata")
        #expect(SerbianFormatter.formatHoursCount(5, locale: .srLatn) == "5 sati")
        #expect(SerbianFormatter.formatHoursCount(11, locale: .srLatn) == "11 sati")
        #expect(SerbianFormatter.formatHoursCount(21, locale: .srLatn) == "21 sat")
        #expect(SerbianFormatter.formatHoursCount(24, locale: .srLatn) == "24 sata")
        #expect(SerbianFormatter.formatHoursCount(24, locale: .en) == "24 hours")

        #expect(SerbianFormatter.formatPlural(count: 1, one: "pelena", few: "pelene", many: "pelena") == "1 pelena")
        #expect(SerbianFormatter.formatPlural(count: 2, one: "pelena", few: "pelene", many: "pelena") == "2 pelene")
        #expect(SerbianFormatter.formatPlural(count: 5, one: "pelena", few: "pelene", many: "pelena") == "5 pelena")
        #expect(SerbianFormatter.formatPlural(count: 24, one: "pelena", few: "pelene", many: "pelena") == "24 pelene")
    }

    @Test("ml/oz conversion, day headings, gender-neutral baby age, and non-diagnostic stool notes")
    func volumeUnitsDayHeadingAgeAndStoolNotes() {
        #expect(SerbianFormatter.mlToOz(90) == 3.0)
        #expect(SerbianFormatter.ozToMl(3.0) == 89)
        #expect(SerbianFormatter.formatVolume(ml: 120, unit: .ml, locale: .srLatn) == "120 ml")
        #expect(SerbianFormatter.formatVolume(ml: 90, unit: .oz, locale: .en) == "3.0 oz")
        #expect(SerbianFormatter.formatVolume(ml: 90, unit: .oz, locale: .srLatn) == "3,0 oz")

        let belgrade = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 15, minute: 0)
        #expect(
            SerbianFormatter.formatDayHeading(for: "2026-11-21", now: now, timeZone: belgrade, locale: .srLatn)
                == "Danas")
        #expect(
            SerbianFormatter.formatDayHeading(for: "2026-11-20", now: now, timeZone: belgrade, locale: .srLatn)
                == "Juče")
        #expect(
            SerbianFormatter.formatDayHeading(for: "2026-11-18", now: now, timeZone: belgrade, locale: .en).contains(
                "Nov 18"))

        let bornToday = SerbianFormatter.formatBabyAge(
            birthDateIso: "2026-11-21", now: now, timeZone: belgrade, locale: .srLatn)
        #expect(bornToday == "Danas rođena beba")

        for note in StoolNote.allCases {
            let sr = SerbianFormatter.formatStoolNote(note, locale: .srLatn)
            let en = SerbianFormatter.formatStoolNote(note, locale: .en)
            #expect(!sr.label.isEmpty && !sr.observationNote.isEmpty)
            #expect(!en.label.isEmpty && !en.observationNote.isEmpty)
            #expect(!sr.observationNote.lowercased().contains("sve je u redu"))
        }
    }

    @Test("Observation time formats today, yesterday, dates, and travel offsets accurately")
    func observationTimeTodayYesterdayOlderAndTravelOffset() {
        let belgrade = SyntheticFixtures.belgradeTZ
        let newYork = SyntheticFixtures.newYorkTZ
        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 15, minute: 0)

        let todayEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 2, minute: 14),
            timeZone: belgrade,
            payload: .diaper(DiaperDetails(diaperType: .wet))
        )
        #expect(
            SerbianFormatter.formatObservationTime(todayEvent, now: now, displayTimeZone: belgrade, locale: .srLatn)
                == "danas u 02:14"
        )

        let yesterdayEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 20, hour: 22, minute: 14),
            timeZone: belgrade,
            payload: .feed(FeedDetails())
        )
        #expect(
            SerbianFormatter.formatObservationTime(yesterdayEvent, now: now, displayTimeZone: belgrade, locale: .srLatn)
                == "juče u 22:14"
        )

        let olderSameYear = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 18, hour: 8, minute: 5),
            timeZone: belgrade,
            payload: .diaper(DiaperDetails())
        )
        #expect(
            SerbianFormatter.formatObservationTime(olderSameYear, now: now, displayTimeZone: belgrade, locale: .srLatn)
                == "18. nov u 08:05"
        )

        let priorYear = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: belgrade, year: 2025, month: 12, day: 31, hour: 23, minute: 50),
            timeZone: belgrade,
            payload: .diaper(DiaperDetails())
        )
        #expect(
            SerbianFormatter.formatObservationTime(priorYear, now: now, displayTimeZone: belgrade, locale: .srLatn)
                == "31.12.2025. u 23:50"
        )

        let nyDate = SyntheticFixtures.date(in: newYork, year: 2026, month: 11, day: 21, hour: 8, minute: 0)
        let nyEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: nyDate,
            timeZone: newYork,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 100))
        )
        let formattedFromBelgrade = SerbianFormatter.formatObservationTime(
            nyEvent,
            now: now,
            displayTimeZone: belgrade,
            locale: .srLatn
        )
        #expect(formattedFromBelgrade.contains("(UTC-05:00)"))
    }

    @Test("Shift handoff formatting localizes brand, nickname opt-in, timer state, and disclaimer")
    func shiftHandoffFormattingSerbianAndEnglish() {
        let belgrade = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 7, minute: 15)
        let feed = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-95 * 60),
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )
        let snapshot = ShiftHandoffSnapshot(
            lastFeed: feed,
            lastDiaper: nil,
            lastCompletedSleep: nil,
            isLocalSleepTimerRunning: true,
            isLocalFeedTimerRunning: true,
            recentLast24h: [feed],
            generatedAtUtc: now
        )

        let srDefault = SerbianFormatter.formatShiftHandoffText(
            snapshot,
            displayTimeZone: belgrade,
            locale: .srLatn,
            optionalNickname: nil
        )
        #expect(srDefault.contains("Mali Ritam · Za smenu (07:15)"))
        #expect(srDefault.contains("Dojenje, leva"))
        #expect(srDefault.contains("Spavanje u toku"))
        #expect(srDefault.contains("Dojenje u toku"))
        #expect(srDefault.contains("Ovo su samo zabeleženi unosi, ne ceo pregled dana."))
        #expect(!srDefault.contains("Sunce"))

        let srWithNick = SerbianFormatter.formatShiftHandoffText(
            snapshot,
            displayTimeZone: belgrade,
            locale: .srLatn,
            optionalNickname: "Sunce"
        )
        #expect(srWithNick.contains("Mali Ritam · Za smenu (07:15) · Sunce"))

        let enText = SerbianFormatter.formatShiftHandoffText(
            snapshot,
            displayTimeZone: belgrade,
            locale: .en,
            optionalNickname: nil
        )
        #expect(enText.contains("Little Rhythm · Shift handoff (07:15)"))
        #expect(enText.contains("Breastfeed, left"))
        #expect(enText.contains("Sleep in progress"))
        #expect(enText.contains("Feed in progress"))
    }

    @Test("FamilyPostcardFormatter is sparse-safe, gender-neutral, and excludes Care")
    func familyPostcardSparseSafeAndGenderNeutral() {
        let now = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 18, minute: 0)
        let empty = FamilyPostcardSnapshot.build(events: [], now: now)
        let emptySr = FamilyPostcardFormatter.format(snapshot: empty, locale: .srLatn)
        #expect(emptySr.contains("još nema zabeleženih unosa"))
        #expect(!emptySr.contains("0 pelena"))
        #expect(!emptySr.contains("dečak"))

        let feedOnly = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-3600),
            payload: .feed(FeedDetails(method: .breast, breastSide: .left))
        )
        let feedSnap = FamilyPostcardSnapshot.build(events: [feedOnly], now: now)
        let feedSr = FamilyPostcardFormatter.format(snapshot: feedSnap, locale: .srLatn, optionalNickname: "Zvezda")
        #expect(feedSr == "Zvezda. Hranjenja: 1.\nZa 24 sata: 1 hranjenje.")
        #expect(!feedSr.contains("pelena"))
        #expect(!feedSr.contains("sna"))

        let fullEvents = [
            feedOnly,
            SyntheticFixtures.makeEvent(
                occurredAtUtc: now.addingTimeInterval(-7200),
                payload: .sleep(SleepDetails(endedAtUtc: now.addingTimeInterval(-3600)))),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: now.addingTimeInterval(-1800), payload: .diaper(DiaperDetails(diaperType: .both))),
            SyntheticFixtures.makeEvent(
                occurredAtUtc: now.addingTimeInterval(-900), payload: .tummyTime(TummyTimeDetails(durationMinutes: 5))),
        ]
        let fullSnap = FamilyPostcardSnapshot.build(events: fullEvents, now: now)
        let ageEn = SerbianFormatter.formatWorldDayLabel(
            birthDateIso: "2026-10-10", now: now, timeZone: SyntheticFixtures.belgradeTZ, locale: .en
        )
        #expect(ageEn == "Day 43 in this world")
        let fullEn = FamilyPostcardFormatter.format(
            snapshot: fullSnap, locale: .en, optionalNickname: "Star", optionalAgeLabel: ageEn
        )
        #expect(
            fullEn
                == "Star, day 43 in the world. Longest sleep: 1 h.\nLast 24 hours: 1 h of sleep, 1 feed, 1 diaper, 5 min of tummy time."
        )
        let fullSr = FamilyPostcardFormatter.format(
            snapshot: fullSnap, optionalNickname: "Mia", optionalAgeLabel: "Dan 43 na ovom svetu"
        )
        #expect(
            fullSr
                == "Mia, dan 43 na ovom svetu. Najduži san: 1 h.\nZa 24 sata: 1 h sna, 1 hranjenje, 1 pelena, 5 min na stomaku."
        )

        // < 60s completed sleep edge case must never emit trailing ": ."
        let shortSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: now.addingTimeInterval(-120),
            payload: .sleep(SleepDetails(endedAtUtc: now.addingTimeInterval(-75)))
        )
        let shortSnap = FamilyPostcardSnapshot.build(events: [shortSleep], now: now)
        #expect(shortSnap.hasAnyRecords == true)
        #expect(shortSnap.totalSleepSeconds24h == 45)
        let shortSr = FamilyPostcardFormatter.format(snapshot: shortSnap, locale: .srLatn)
        let shortEn = FamilyPostcardFormatter.format(snapshot: shortSnap, locale: .en)
        #expect(!shortSr.contains(": ."))
        #expect(!shortEn.contains(": ."))
        #expect(shortSr.contains("Najduži san: < 1 min.\nZa 24 sata: < 1 min sna"))
        #expect(shortEn.contains("Longest sleep: < 1 min.\nLast 24 hours: < 1 min of sleep"))

        // Defense-in-depth if synthetic snapshot has hasAnyRecords == true with all zero counts
        let syntheticEmptyParts = FamilyPostcardSnapshot(
            generatedAtUtc: now,
            totalSleepSeconds24h: 0,
            isSleepActive: false,
            feedCount24h: 0,
            bottleVolumeMl24h: 0,
            wetDiaperCount24h: 0,
            dirtyDiaperCount24h: 0,
            unspecifiedDiaperCount24h: 0,
            tummyTimeMinutes24h: 0,
            hasAnyRecords: true,
            diaperChangeCount24h: 0
        )
        let fallbackSr = FamilyPostcardFormatter.format(snapshot: syntheticEmptyParts, locale: .srLatn)
        let fallbackEn = FamilyPostcardFormatter.format(snapshot: syntheticEmptyParts, locale: .en)
        #expect(!fallbackSr.contains(": ."))
        #expect(!fallbackEn.contains(": ."))
        #expect(fallbackSr.contains("još nema zabeleženih unosa"))
        #expect(fallbackEn.contains("no recorded entries yet"))
    }

    @Test("Postcard highlights the longest completed interval inside the 24-hour window")
    func postcardClipsSleepToWindowAndCountsBothDiapersOnce() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let sleepEvents = [1_470, 900, 620].map { minutesAgo in
            let start = now.addingTimeInterval(-Double(minutesAgo * 60))
            let length = minutesAgo == 1_470 ? 220 : 190
            return SyntheticFixtures.makeEvent(
                occurredAtUtc: start,
                payload: .sleep(SleepDetails(endedAtUtc: start.addingTimeInterval(Double(length * 60))))
            )
        }
        let feeds = (1...8).map { hoursAgo in
            SyntheticFixtures.makeEvent(
                occurredAtUtc: now.addingTimeInterval(-Double(hoursAgo * 3_600)),
                payload: .feed(FeedDetails())
            )
        }
        let diapers = (1...6).map { hoursAgo in
            SyntheticFixtures.makeEvent(
                occurredAtUtc: now.addingTimeInterval(-Double(hoursAgo * 3_600)),
                payload: .diaper(DiaperDetails(diaperType: .both))
            )
        }
        let snapshot = FamilyPostcardSnapshot.build(events: sleepEvents + feeds + diapers, now: now)
        let text = FamilyPostcardFormatter.format(
            snapshot: snapshot, optionalNickname: "Mia", optionalAgeLabel: "Dan 43 na ovom svetu"
        )
        let anonymous = FamilyPostcardFormatter.format(snapshot: snapshot, optionalAgeLabel: "Dan 43 na ovom svetu")
        #expect(anonymous.hasPrefix("Naša beba, dan 43 na ovom svetu."))
        #expect(
            text
                == "Mia, dan 43 na ovom svetu. Najduži san: 3 h 10 min.\nZa 24 sata: 9 h 30 min sna, 8 hranjenja, 6 pelena."
        )
    }

    @Test("CSV exporter v2 exports 18 factual columns, unit display, and neutralizes formula injection")
    func csvExportSchemaOrderingAndFormulaInjectionSafety() {
        let belgrade = SyntheticFixtures.belgradeTZ
        let t1 = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 20, hour: 21, minute: 0)
        let t2 = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 1, minute: 30)
        let t3 = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 3, minute: 15)
        let t4 = SyntheticFixtures.date(in: belgrade, year: 2026, month: 11, day: 21, hour: 4, minute: 0)

        let e1 = SyntheticFixtures.makeEvent(
            occurredAtUtc: t1,
            timeZone: belgrade,
            payload: .sleep(SleepDetails(endedAtUtc: t2, tags: [.crib, .activeTwitchy], note: "=1+1"))
        )
        let e2 = SyntheticFixtures.makeEvent(
            occurredAtUtc: t2,
            timeZone: belgrade,
            payload: .feed(FeedDetails(method: .bottle, bottleContent: .formula, volumeMl: 110))
        )
        let e3 = SyntheticFixtures.makeEvent(
            occurredAtUtc: t3,
            timeZone: belgrade,
            payload: .diaper(DiaperDetails(diaperType: .both, stoolNote: .mustard))
        )
        let e4 = SyntheticFixtures.makeEvent(
            occurredAtUtc: t4,
            timeZone: belgrade,
            payload: .tummyTime(TummyTimeDetails(durationMinutes: 6, note: "Na prostirci"))
        )

        let deleted = SyntheticFixtures.makeEvent(
            occurredAtUtc: t2.addingTimeInterval(60),
            timeZone: belgrade,
            payload: .diaper(DiaperDetails(diaperType: .wet)),
            deletedAtUtc: t3
        )

        let result = CSVExporter.export(
            events: [e4, e3, deleted, e1, e2],
            exportedAt: t4,
            timeZone: belgrade,
            locale: .srLatn,
            volumeUnit: .ml
        )

        #expect(result.filename == "mali-ritam-zapisi-2026-11-21.csv")
        #expect(result.rowCount == 4)

        let lines = result.content.split(separator: "\n", omittingEmptySubsequences: true).map(String.init)
        #expect(lines.count == 5)
        #expect(
            lines[0]
                == "schema_version,occurred_at_utc,utc_offset,entered_tz,kind,ended_at_utc,feed_method,breast_side,left_duration_sec,right_duration_sec,bottle_content,volume_ml,volume_display,diaper_type,stool_note,sleep_tags,tummy_time_min,note"
        )
        #expect(lines[1].hasPrefix("2,"))
        #expect(lines[1].contains("crib|active_twitchy"))
        #expect(lines[1].contains("'=1+1"))
        #expect(lines[2].contains(",feed,,bottle,,,,formula,110,110 ml,"))
        #expect(lines[3].contains(",diaper,,,,,,,,,both,mustard,"))
        #expect(lines[4].contains(",tummy_time,,,,,,,,,,,,6,Na prostirci"))
        #expect(!result.content.contains(e1.id.uuidString))
        #expect(!result.content.contains(e2.id.uuidString))

        #expect(CSVExporter.sanitizeFormulaCell("=CMD|'/C calc'!A0") == "'=CMD|'/C calc'!A0")
        #expect(CSVExporter.sanitizeFormulaCell("+1+1") == "'+1+1")
        #expect(CSVExporter.sanitizeFormulaCell("-2") == "'-2")
        #expect(CSVExporter.sanitizeFormulaCell("@SUM(A1:A2)") == "'@SUM(A1:A2)")
        #expect(CSVExporter.sanitizeFormulaCell("\t=1") == "'\t=1")
        #expect(CSVExporter.sanitizeFormulaCell("\r=1") == "'\r=1")
        #expect(CSVExporter.sanitizeFormulaCell("\n=1+1") == "'\n=1+1")
        #expect(CSVExporter.sanitizeFormulaCell("\r\n=1+1") == "'\r\n=1+1")
        #expect(CSVExporter.escapeCSVField("a,b") == "\"a,b\"")
        #expect(CSVExporter.escapeCSVField("=1,2") == "\"'=1,2\"")
        #expect(CSVExporter.escapeCSVField("\n=1+1") == "\"'\n=1+1\"")
        #expect(CSVExporter.escapeCSVField("\r\n=1+1") == "\"'\r\n=1+1\"")

        let crlfFormulaEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: t4.addingTimeInterval(60),
            timeZone: belgrade,
            payload: .diaper(DiaperDetails(diaperType: .wet, note: "\r\n=1+1"))
        )
        let crlfExport = CSVExporter.export(events: [crlfFormulaEvent], exportedAt: t4, timeZone: belgrade)
        #expect(crlfExport.content.contains("\"'\\r\\n=1+1\"".replacingOccurrences(of: "\\r\\n", with: "\r\n")))

        let enResult = CSVExporter.export(events: [], exportedAt: t3, timeZone: belgrade, locale: .en)
        #expect(enResult.filename == "little-rhythm-records-2026-11-21.csv")
        #expect(enResult.rowCount == 0)
    }

    @Test("MomSupportCatalog v2 contains 18 bilingual notes and zero forbidden copy")
    func momSupportCatalogContainsZeroForbiddenMedicalOrGenderedWords() {
        let forbiddenWords: Set<String> = [
            "spavao", "spavala", "jeo", "jela", "dečak", "devojčica",
            "sin", "ćerka", "muško", "žensko", "napredovao", "napredovala",
            "dobio", "dobila", "hidratacija", "doza", "terapija",
            "dijagnoza", "lek", "hydrated", "he", "she", "his", "her",
            "boy", "girl", "dose", "diagnosis", "propustila", "kasniš",
            "streak",
        ]
        let forbiddenPhrases = [
            "sve je u redu", "siguran dokaz", "dovoljno mleka",
            "dovoljno sna", "odlično napreduje", "zdrav ritam",
            "preporučena strana", "prozor budnosti", "trening sna",
            "moraš danas", "enough milk", "all is well", "healthy rhythm",
        ]

        #expect(MomSupportCatalog.allNotes.count == 18)
        #expect(
            MomSupportCatalog.nextNote(after: MomSupportCatalog.allNotes.first?.id).id
                == MomSupportCatalog.allNotes[1].id)
        for note in MomSupportCatalog.allNotes {
            let srLower = note.textSr.lowercased()
            let enLower = note.textEn.lowercased()
            #expect(!srLower.isEmpty)
            #expect(!enLower.isEmpty)

            let srWithoutNegatedMust = srLower.replacingOccurrences(of: "ne moraš", with: "")
            let srWords = Set(srWithoutNegatedMust.split { !$0.isLetter }.map(String.init))
            #expect(!srWords.contains("moraš"))

            let enWords = Set(enLower.split { !$0.isLetter }.map(String.init))
            for word in forbiddenWords {
                #expect(!srWords.contains(word))
                #expect(!enWords.contains(word))
            }
            for phrase in forbiddenPhrases {
                #expect(!srLower.contains(phrase))
                #expect(!enLower.contains(phrase))
            }
        }
    }
}
