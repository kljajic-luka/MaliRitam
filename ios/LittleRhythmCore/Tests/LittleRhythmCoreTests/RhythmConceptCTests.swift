import Foundation
import RhythmDomain
import Testing

@Suite("RhythmConceptC (Build #1 Session R7)")
struct RhythmConceptCTests {
    @Test("Empty day returns zero blocks/markers, 24 zero hourly buckets, and silent scrub")
    func emptyDaySnapshotAndSilentScrub() {
        let timeZone = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 15, minute: 0)
        let snapshot = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: [], now: now, timeZone: timeZone
        )
        #expect(!snapshot.hasAnyRecords)
        #expect(snapshot.sleepBlocks.isEmpty)
        #expect(snapshot.feedMarkers.isEmpty)
        #expect(snapshot.diaperMarkers.isEmpty)
        #expect(snapshot.totalSleepMinutes == 0)
        #expect(snapshot.longestSleepMinutes == 0)
        #expect(snapshot.hourlySleepMinutes == Array(repeating: 0, count: 24))
        #expect(snapshot.nowMinuteOfDay == 900.0)
        #expect(snapshot.futureStartMinute == 900.0)
        #expect(snapshot.futureEndMinute == 1440.0)

        var detector = RhythmScrubCrossDetector()
        for minute in stride(from: 0.0, to: 1440.0, by: 30.0) {
            let update = detector.update(atMinute: minute, in: snapshot)
            #expect(update.event == nil)
            #expect(!update.didCrossIntoEvent)
        }
    }

    @Test("Dense day with 16 feeds, 8 naps, and 12 diapers preserves every event and scrub crossings")
    func denseDaySixteenFeedsEightNapsTwelveDiapers() {
        let timeZone = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 23, minute: 50)
        let events = makeDenseDayEvents(timeZone: timeZone)

        let snapshot = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: events, now: now, timeZone: timeZone
        )
        #expect(snapshot.hasAnyRecords)
        #expect(snapshot.sleepBlocks.count == 8)
        #expect(snapshot.feedMarkers.count == 16)
        #expect(snapshot.diaperMarkers.count == 12)
        #expect(snapshot.totalSleepMinutes == 360)
        #expect(snapshot.longestSleepMinutes == 45)
        #expect(snapshot.feedCount == 16)
        #expect(snapshot.diaperCount == 12)

        var detector = RhythmScrubCrossDetector()
        var crossedSleep = 0
        var crossedFeed = 0
        var crossedDiaper = 0
        for minute in stride(from: 0.0, to: 1440.0, by: 5.0) {
            let update = detector.update(atMinute: minute, in: snapshot, pointToleranceMinutes: 6.0)
            if update.didCrossIntoEvent {
                switch update.event {
                case .sleep: crossedSleep += 1
                case .feed: crossedFeed += 1
                case .diaper: crossedDiaper += 1
                case nil: Issue.record("didCrossIntoEvent must never be true when event is nil")
                }
            }
        }
        #expect(crossedSleep >= 8)
        #expect(crossedFeed >= 12)
        #expect(crossedDiaper >= 10)
    }

    @Test("Midnight-bridged sleep in Tonight window renders as one continuous wrapping block")
    func midnightBridgedSleepAndTonightWindow() {
        let timeZone = SyntheticFixtures.belgradeTZ
        let nowEarlyMorning = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 3, minute: 17)
        #expect(RhythmConceptCBuilder.defaultMode(now: nowEarlyMorning, timeZone: timeZone) == .tonight)

        let sleepStart = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 20, hour: 21, minute: 30)
        let sleepEnd = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 2, minute: 15)
        let bridgedSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: sleepStart, timeZone: timeZone, payload: .sleep(.init(endedAtUtc: sleepEnd))
        )
        let feedAtMidnight = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 2, minute: 30),
            timeZone: timeZone, payload: .feed(.init(method: .breast, breastSide: .left))
        )

        let tonight = RhythmConceptCBuilder.buildSnapshot(
            mode: .tonight, events: [bridgedSleep, feedAtMidnight], now: nowEarlyMorning, timeZone: timeZone
        )
        #expect(tonight.spannedDayIndices == [0, 1])
        #expect(tonight.sleepBlocks.count == 1)
        let block = tonight.sleepBlocks[0]
        #expect(block.wrapsMidnight)
        #expect(block.isBridgedAcrossMidnight)
        #expect(block.startMinute == 21.5 * 60.0)
        #expect(block.endMinute == 2.25 * 60.0)
        #expect(block.durationMinutes == 285)
        #expect(tonight.totalSleepMinutes == 285)
        #expect(tonight.longestSleepMinutes == 285)
        #expect(tonight.feedCount == 1)
        #expect(RhythmConceptCGeometry.sleepBlock(block, containsMinute: 23.0 * 60.0))
        #expect(RhythmConceptCGeometry.sleepBlock(block, containsMinute: 1.0 * 60.0))
        #expect(!RhythmConceptCGeometry.sleepBlock(block, containsMinute: 12.0 * 60.0))

        let nowLateEvening = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 22, minute: 30)
        #expect(RhythmConceptCBuilder.defaultMode(now: nowLateEvening, timeZone: timeZone) == .tonight)
        let eveningSnap = RhythmConceptCBuilder.buildSnapshot(
            mode: .tonight, events: [bridgedSleep], now: nowLateEvening, timeZone: timeZone
        )
        #expect(eveningSnap.spannedDayIndices == [0])
        #expect(eveningSnap.sleepBlocks.isEmpty)

        let crossingStart = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 5, minute: 30)
        let crossingEnd = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 7, minute: 30)
        let crossingSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: crossingStart, timeZone: timeZone, payload: .sleep(.init(endedAtUtc: crossingEnd))
        )
        let calDay = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: [crossingSleep], now: nowLateEvening, timeZone: timeZone
        )
        #expect(calDay.sleepBlocks.count == 1)
        #expect(calDay.nightSleepMinutes == 60)
        #expect(calDay.daySleepMinutes == 60)
    }

    @Test("Europe/Belgrade DST spring-forward and fall-back nights preserve exact elapsed minutes and valid arcs")
    func belgradeDSTSpringForwardAndFallBack() {
        let timeZone = SyntheticFixtures.belgradeTZ
        let springStart = SyntheticFixtures.date(in: timeZone, year: 2026, month: 3, day: 29, hour: 1, minute: 30)
        let springEnd = SyntheticFixtures.date(in: timeZone, year: 2026, month: 3, day: 29, hour: 3, minute: 30)
        let springSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: springStart, timeZone: timeZone, payload: .sleep(.init(endedAtUtc: springEnd))
        )
        let springNow = SyntheticFixtures.date(in: timeZone, year: 2026, month: 3, day: 29, hour: 5, minute: 0)
        let springSnap = RhythmConceptCBuilder.buildSnapshot(
            mode: .tonight, events: [springSleep], now: springNow, timeZone: timeZone
        )
        #expect(springSnap.sleepBlocks.count == 1)
        #expect(springSnap.totalSleepMinutes == 60)
        #expect(springSnap.sleepBlocks[0].startMinute == 90.0)
        #expect(springSnap.sleepBlocks[0].endMinute == 210.0)
        #expect(!springSnap.sleepBlocks[0].wrapsMidnight)

        var utcCal = Calendar(identifier: .gregorian)
        utcCal.timeZone = SyntheticFixtures.gmtTZ
        let fallStart =
            utcCal.date(from: DateComponents(year: 2026, month: 10, day: 25, hour: 0, minute: 15))
            ?? Date(timeIntervalSince1970: 0)
        let fallEnd =
            utcCal.date(from: DateComponents(year: 2026, month: 10, day: 25, hour: 1, minute: 10))
            ?? Date(timeIntervalSince1970: 0)
        let fallSleep = SyntheticFixtures.makeEvent(
            occurredAtUtc: fallStart, timeZone: timeZone, payload: .sleep(.init(endedAtUtc: fallEnd))
        )
        let fallNow = fallEnd.addingTimeInterval(3600)
        let fallSnap = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: [fallSleep], now: fallNow, timeZone: timeZone
        )
        #expect(fallSnap.sleepBlocks.count == 1)
        #expect(fallSnap.totalSleepMinutes == 55)
        #expect(!fallSnap.sleepBlocks[0].wrapsMidnight)
        #expect(fallSnap.sleepBlocks[0].endMinute > fallSnap.sleepBlocks[0].startMinute)
        #expect(fallSnap.sleepBlocks[0].endMinute <= 1440.0)
    }

    @Test("Ring geometry enforces Spec §6.2 dimensions, 44-56 pt floating readout, and single-fire crossing haptics")
    func ringGeometryReadoutAndCrossingHaptics() {
        for width in [335.0, 353.0, 390.0] {
            let sized = RhythmConceptCRingMetrics(availableWidth: width)
            #expect(sized.ringDiameter >= 240.0 && sized.ringDiameter <= 272.0)
            #expect(sized.canvasSide <= width + 0.001)
        }
        let metrics = RhythmConceptCRingMetrics(availableWidth: 353.0)
        #expect(metrics.strokeWidth >= 16.0 && metrics.strokeWidth <= 20.0)
        #expect(RhythmConceptCRingMetrics.trackOpacity >= 0.18 && RhythmConceptCRingMetrics.trackOpacity <= 0.22)
        #expect(metrics.feedOrbitRadius > metrics.ringRadius + metrics.strokeWidth / 2.0)
        #expect(metrics.diaperOuterRadius < metrics.ringRadius - metrics.strokeWidth / 2.0)

        let readout = metrics.floatingReadoutPosition(thumbX: metrics.centerX, thumbY: metrics.centerY + 40.0)
        let deltaY = (metrics.centerY + 40.0) - readout.y
        #expect(deltaY >= 44.0 && deltaY <= 56.0)

        for expectedMinute in [0.0, 360.0, 720.0, 1080.0] {
            let point = RhythmConceptCGeometry.pointOnCircle(
                centerX: metrics.centerX, centerY: metrics.centerY, radius: metrics.ringRadius, minute: expectedMinute
            )
            let decoded = RhythmConceptCGeometry.minute(
                forPointX: point.x, pointY: point.y, centerX: metrics.centerX, centerY: metrics.centerY
            )
            #expect(RhythmConceptCGeometry.circularMinuteDistance(decoded, expectedMinute) < 0.01)
        }

        let timeZone = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 15, minute: 0)
        let napEnd = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 11, minute: 0)
        let nap = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 9, minute: 0),
            timeZone: timeZone, payload: .sleep(.init(endedAtUtc: napEnd))
        )
        let snapshot = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: [nap], now: now, timeZone: timeZone
        )
        var detector = RhythmScrubCrossDetector()
        #expect(!detector.update(atMinute: 480.0, in: snapshot).didCrossIntoEvent)
        #expect(detector.update(atMinute: 560.0, in: snapshot).didCrossIntoEvent)
        #expect(!detector.update(atMinute: 600.0, in: snapshot).didCrossIntoEvent)
        #expect(!detector.update(atMinute: 720.0, in: snapshot).didCrossIntoEvent)
        #expect(detector.update(atMinute: 580.0, in: snapshot).didCrossIntoEvent)
    }

    @Test("7-day strip isolates babyId, excludes soft-deleted events, and UserPreferences decodes legacy JSON")
    func stripIsolationAndPreferencesBackwardCompatibility() throws {
        let timeZone = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 14, minute: 0)
        let otherBaby = UUID()
        let validFeed = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 10, minute: 0),
            timeZone: timeZone, payload: .feed(.init(method: .breast))
        )
        var deletedFeed = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 11, minute: 0),
            timeZone: timeZone, payload: .feed(.init(method: .bottle))
        )
        deletedFeed.deletedAtUtc = now
        var otherBabyFeed = SyntheticFixtures.makeEvent(
            occurredAtUtc: SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 12, minute: 0),
            timeZone: timeZone, payload: .feed(.init(method: .bottle))
        )
        otherBabyFeed.babyId = otherBaby

        let rows = RhythmConceptCBuilder.buildStripRows(
            events: [validFeed, deletedFeed, otherBabyFeed], now: now, timeZone: timeZone,
            babyId: BabyProfile.defaultBabyId
        )
        #expect(rows.count == 7)
        #expect(rows[0].feedCount == 1)
        #expect(rows[0].nowMinuteOfDay == 840.0)
        #expect(rows[1].nowMinuteOfDay == nil)

        let legacyJSON = Data(#"{"hasCompletedOnboarding":true}"#.utf8)
        let decoded = try JSONDecoder().decode(UserPreferences.self, from: legacyJSON)
        #expect(decoded.hasCompletedOnboarding)
        #expect(!decoded.hasSeenRitamConceptCHint)
    }
}

extension RhythmConceptCTests {
    private func makeDenseDayEvents(timeZone: TimeZone) -> [BabyEvent] {
        var events: [BabyEvent] = []
        for napIndex in 0..<8 {
            let start = SyntheticFixtures.date(
                in: timeZone, year: 2026, month: 11, day: 21, hour: 1 + napIndex * 3, minute: 0
            )
            events.append(
                SyntheticFixtures.makeEvent(
                    occurredAtUtc: start, timeZone: timeZone,
                    payload: .sleep(.init(endedAtUtc: start.addingTimeInterval(45 * 60)))
                )
            )
        }
        for feedIndex in 0..<16 {
            let minutes = 20 + feedIndex * 85
            let start = SyntheticFixtures.date(
                in: timeZone, year: 2026, month: 11, day: 21, hour: minutes / 60, minute: minutes % 60
            )
            events.append(
                SyntheticFixtures.makeEvent(
                    occurredAtUtc: start, timeZone: timeZone,
                    payload: .feed(.init(method: feedIndex.isMultiple(of: 2) ? .breast : .bottle, volumeMl: 90))
                )
            )
        }
        for diaperIndex in 0..<12 {
            let minutes = 45 + diaperIndex * 115
            let start = SyntheticFixtures.date(
                in: timeZone, year: 2026, month: 11, day: 21, hour: minutes / 60, minute: minutes % 60
            )
            events.append(
                SyntheticFixtures.makeEvent(
                    occurredAtUtc: start, timeZone: timeZone, payload: .diaper(.init(diaperType: .wet))
                )
            )
        }
        return events
    }
}
