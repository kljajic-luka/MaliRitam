import Foundation
import RhythmDomain
import Testing

@Suite("RhythmConceptC Geometry & Boundaries (Build #1 Session R7)")
struct RhythmConceptCGeometryTests {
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

        let topThumbY = metrics.centerY - metrics.ringRadius
        let topReadout = metrics.floatingReadoutPosition(thumbX: metrics.centerX, thumbY: topThumbY)
        #expect(abs(topReadout.y - topThumbY) >= 44.0 && abs(topReadout.y - topThumbY) <= 56.0)
        #expect(metrics.isWithinRingTouchBand(pointX: metrics.centerX, pointY: topThumbY))
        #expect(!metrics.isWithinRingTouchBand(pointX: metrics.centerX, pointY: metrics.centerY))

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

    @Test("Tonight includes feed/diaper logged at exact now, and active overnight sleep never inflates yesterday")
    func tonightIncludesExactNowAndPastDayIsNotActive() {
        let timeZone = SyntheticFixtures.belgradeTZ
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 2, minute: 0)
        let sleepStart = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 20, hour: 23, minute: 0)
        let activeSleep = ActiveSleepDraft(
            startedAtUtc: sleepStart, enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: 3600, createdAtUtc: sleepStart
        )
        let feedAtNow = SyntheticFixtures.makeEvent(
            occurredAtUtc: now, timeZone: timeZone, payload: .feed(.init(method: .breast))
        )
        let diaperAtNow = SyntheticFixtures.makeEvent(
            occurredAtUtc: now, timeZone: timeZone, payload: .diaper(.init(diaperType: .wet))
        )

        let tonight = RhythmConceptCBuilder.buildSnapshot(
            mode: .tonight, events: [feedAtNow, diaperAtNow], activeSleep: activeSleep, now: now, timeZone: timeZone
        )
        #expect(tonight.feedCount == 1)
        #expect(tonight.diaperCount == 1)
        #expect(tonight.activeSleepStartedAtUtc == sleepStart)
        #expect(tonight.sleepBlocks.first?.isActive == true)
        #expect(tonight.totalSleepMinutes == 180)

        let today = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: [], activeSleep: activeSleep, now: now, timeZone: timeZone
        )
        #expect(today.activeSleepStartedAtUtc == sleepStart)
        #expect(today.sleepBlocks.first?.isActive == true)
        #expect(today.totalSleepMinutes == 120)

        let yesterday = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(1), events: [], activeSleep: activeSleep, now: now, timeZone: timeZone
        )
        #expect(yesterday.activeSleepStartedAtUtc == nil)
        #expect(yesterday.sleepBlocks.count == 1)
        #expect(yesterday.sleepBlocks[0].isActive == false)
        #expect(yesterday.totalSleepMinutes == 60)
    }

    @Test("Tonight active sleep stays live when same-boot MonotonicSample leads wall-clock now")
    func tonightActiveSleepStaysLiveUnderSameBootMonotonicSkew() {
        let timeZone = SyntheticFixtures.belgradeTZ
        let sleepStart = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 20, hour: 23, minute: 0)
        let now = SyntheticFixtures.date(in: timeZone, year: 2026, month: 11, day: 21, hour: 2, minute: 0)
        // Elapsed wall clock is 10_800 s; monotonic sample is +1.5 s ahead (e.g., T1 > T0 or minor NTP slew).
        let activeSleep = ActiveSleepDraft(
            startedAtUtc: sleepStart,
            enteredTimeZoneId: timeZone.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: sleepStart,
            bootSessionId: "boot-test-1",
            startedMonotonicSeconds: 1_000.0
        )
        let monotonic = MonotonicSample(bootSessionId: "boot-test-1", continuousSeconds: 1_000.0 + 10_801.5)

        let tonight = RhythmConceptCBuilder.buildSnapshot(
            mode: .tonight, events: [], activeSleep: activeSleep, now: now, timeZone: timeZone, monotonic: monotonic
        )
        #expect(tonight.activeSleepStartedAtUtc == sleepStart)
        #expect(tonight.sleepBlocks.count == 1)
        #expect(tonight.sleepBlocks[0].isActive == true)

        let today = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(0), events: [], activeSleep: activeSleep, now: now, timeZone: timeZone,
            monotonic: monotonic
        )
        #expect(today.activeSleepStartedAtUtc == sleepStart)
        #expect(today.sleepBlocks.first?.isActive == true)

        let yesterday = RhythmConceptCBuilder.buildSnapshot(
            mode: .calendarDay(1), events: [], activeSleep: activeSleep, now: now, timeZone: timeZone,
            monotonic: monotonic
        )
        #expect(yesterday.activeSleepStartedAtUtc == nil)
        #expect(yesterday.sleepBlocks.first?.isActive == false)
    }
}
