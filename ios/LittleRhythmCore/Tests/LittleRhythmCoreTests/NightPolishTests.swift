import Foundation
import Testing

@testable import LittleRhythmCore

/// Night polish PR (`FD #25`): still clock-time hero at night, calmer hedgehog blinks, one witness per log burst.
@Suite("Night Polish")
struct NightPolishTests {
    private let belgradeTZ = SyntheticFixtures.belgradeTZ

    private func makeCal() -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgradeTZ
        return calendar
    }

    private func belgrade(_ day: Int, _ hour: Int, _ minute: Int) -> Date {
        SyntheticFixtures.date(in: belgradeTZ, year: 2026, month: 11, day: day, hour: hour, minute: minute)
    }

    private func summary(feedAt: Date, now: Date, payload: EventPayload) -> HomeDanasSummary {
        let event = SyntheticFixtures.makeEvent(occurredAtUtc: feedAt, timeZone: belgradeTZ, payload: payload)
        return HomeDanasSummary.build(
            events: [event], clock: FixedClock(now: now, timeZone: belgradeTZ), calendar: makeCal(),
            feedTimestampAnchor: .start
        )
    }

    // MARK: - Night clock-time hero

    @Test("Night hero shows the still clock time of the last feed; day keeps the relative interval")
    func nightHeroUsesClockTime() {
        let feedAt = belgrade(24, 2, 14)
        let timed = summary(
            feedAt: feedAt, now: belgrade(24, 3, 40),
            payload: .feed(FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 600))
        )
        #expect(timed.feedHeroPresentation(nightClock: true) == .nightClock(effectiveDateUtc: feedAt))
        #expect(timed.feedHeroPresentation() == .relative(elapsedSeconds: 86 * 60, anchorQualifier: .start))
        #expect(!timed.feedHeroPresentation(nightClock: true).isStale)

        let untimed = summary(
            feedAt: feedAt, now: belgrade(24, 3, 0), payload: .feed(FeedDetails(method: .bottle, volumeMl: 90))
        )
        #expect(untimed.feedHeroPresentation(nightClock: true) == .nightClock(effectiveDateUtc: feedAt))
    }

    @Test("Night hero keeps empty and stale (> 24 h) behavior unchanged")
    func nightHeroKeepsEmptyAndStale() {
        let empty = HomeDanasSummary.build(
            events: [], clock: FixedClock(now: belgrade(24, 3, 0), timeZone: belgradeTZ), calendar: makeCal()
        )
        #expect(empty.feedHeroPresentation(nightClock: true) == .empty)

        let feedAt = belgrade(22, 2, 14)
        let stale = summary(
            feedAt: feedAt, now: belgrade(24, 3, 0), payload: .feed(FeedDetails(method: .bottle, volumeMl: 90))
        )
        #expect(stale.feedHeroPresentation(nightClock: true) == .staleAbsolute(effectiveDateUtc: feedAt))
    }

    // MARK: - Calmer hedgehog

    @Test("Blink gaps are right-skewed: mostly 4–9 s, about 1 in 8 a 12–16 s pause, mean near 7.4 s")
    func blinkGapsAreRightSkewed() {
        let day = MascotConditions(isNightCalm: false, reduceMotion: false)
        var schedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: day), seed: 2_026)
        var starts: [Double] = []
        var previous = MascotEyes.open
        var time = 0.0
        while time < 7_200 {
            let eyes = schedule.sample(at: time).eyes
            if eyes != .open && previous == .open { starts.append(time) }
            previous = eyes
            time += 0.01
        }
        let gaps = zip(starts.dropFirst(), starts).map { $0 - $1 }.filter { $0 >= 1 }
        let longPauses = gaps.filter { $0 >= 12 }.count
        let longRatio = Double(longPauses) / Double(max(1, gaps.count))
        #expect(longRatio > 0.06 && longRatio < 0.20)
        #expect(gaps.allSatisfy { $0 <= 16.5 })
        let mean = gaps.reduce(0, +) / Double(max(1, gaps.count))
        #expect(mean > 6.5 && mean < 8.5)
    }

    @Test("Night Calm blinks less often than day (6–11 s common range)")
    func nightBlinksLess() {
        let nightCalm = MascotConditions(isNightCalm: true, reduceMotion: false)
        let dayCalm = MascotConditions(isNightCalm: false, reduceMotion: false)
        let night = MascotDirector.policy(for: .idle, conditions: nightCalm)
        let day = MascotDirector.policy(for: .idle, conditions: dayCalm)
        #expect(night.blinkIntervalSeconds.lowerBound > day.blinkIntervalSeconds.lowerBound)
        #expect(night.blinkIntervalSeconds.upperBound > day.blinkIntervalSeconds.upperBound)
        #expect(night.longBlinkPauseChance == day.longBlinkPauseChance)
    }

    @Test("One witness per 60 s burst of logs")
    func witnessBurstCap() {
        #expect(MascotDirector.allowsWitness(secondsSinceLastWitness: nil))
        #expect(!MascotDirector.allowsWitness(secondsSinceLastWitness: 0))
        #expect(!MascotDirector.allowsWitness(secondsSinceLastWitness: 59.9))
        #expect(MascotDirector.allowsWitness(secondsSinceLastWitness: 60))
        #expect(MascotDirector.allowsWitness(secondsSinceLastWitness: -5))
    }

    // MARK: - Save vs. undo feel

    @Test("Undo is one soft tap; save is two taps: different shape, softer, by day and at night")
    func undoFeelsDifferentFromSave() {
        for night in [false, true] {
            let commit = HapticPatternCatalog.envelope(for: .logCommit, nightCalm: night).events
            let undo = HapticPatternCatalog.envelope(for: .undoSoft, nightCalm: night).events
            #expect(commit.count == 2 && undo.count == 1)
            #expect(undo[0].intensity < commit[0].intensity * 0.7)
            #expect(undo[0].sharpness < commit[0].sharpness)
        }
    }
}
