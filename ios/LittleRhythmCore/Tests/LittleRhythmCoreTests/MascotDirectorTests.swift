import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Build #1 hedgehog engine: MascotDirector + clip contract (ADR-034, Spec §7)")
struct MascotDirectorTests {
    private let day = MascotConditions(isNightCalm: false, reduceMotion: false)
    private let night = MascotConditions(isNightCalm: true, reduceMotion: false)
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func date(hour: Int, day: Int = 1) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))
            ?? Date(timeIntervalSince1970: 0)
    }

    @Test("Breathing, blink and ear numbers match Spec §7 by day and in Night Calm")
    func policyTable() {
        let idle = MascotDirector.policy(for: .idle, conditions: day)
        #expect(idle.isAnimated && idle.breathPeriodSeconds == 4.5 && idle.bellySwell == 0.018)
        #expect(idle.blinks && idle.blinkIntervalSeconds == 4.0...9.0 && idle.doubleBlinkChance == 0.125)
        #expect(abs(idle.blinkStepSeconds * 3 - 0.18) < 1e-9 && idle.earsTwitch && idle.maxFrameRate <= 30)

        let idleNight = MascotDirector.policy(for: .idle, conditions: night)
        #expect((5.8...6.0).contains(idleNight.breathPeriodSeconds) && idleNight.bellySwell <= 0.01)
        #expect(idleNight.blinks && idleNight.blinkStepSeconds > idle.blinkStepSeconds && !idleNight.earsTwitch)

        let sleepDay = MascotDirector.policy(for: .sleeping, conditions: day)
        #expect(sleepDay.breathPeriodSeconds == 5.5 && !sleepDay.blinks && !sleepDay.showsDriftDots)
        let sleepNight = MascotDirector.policy(for: .sleeping, conditions: night)
        #expect(
            sleepNight.breathPeriodSeconds == 6.0 && sleepNight.showsDriftDots && sleepNight.driftDotOpacity == 0.22)
    }

    @Test("Reduce Motion, offscreen, Low Power and a second continuous animation all freeze the rig")
    func pauseRules() {
        let cases = [
            MascotConditions(isNightCalm: false, reduceMotion: true),
            MascotConditions(isNightCalm: false, reduceMotion: false, isVisible: false),
            MascotConditions(isNightCalm: false, reduceMotion: false, isLowPower: true),
            MascotConditions(isNightCalm: false, reduceMotion: false, suppressContinuous: true),
        ]
        for conditions in cases {
            let policy = MascotDirector.policy(for: .idle, conditions: conditions)
            #expect(!policy.isAnimated && policy.bellySwell == 0 && !policy.blinks && !policy.earsTwitch)
        }
        #expect(!MascotDirector.policy(for: .reader, conditions: night).isAnimated)
        #expect(MascotDirector.policy(for: .reader, conditions: day).isAnimated)
    }

    @Test("Blinks run open → half → closed → half → open in 180 ms, 4–9 s apart or a 12–16 s pause, ~1/8 doubles")
    func blinkSchedule() {
        var schedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: day), seed: 42)
        var starts: [Double] = []
        var sequences: [[MascotEyes]] = []
        var previous = MascotEyes.open
        var current: [MascotEyes] = []
        var time = 0.0
        while time < 3_600 {
            let eyes = schedule.sample(at: time).eyes
            if eyes != previous {
                if previous == .open { starts.append(time) }
                current.append(eyes)
                if eyes == .open {
                    sequences.append(current)
                    current = []
                }
            }
            previous = eyes
            time += 0.005
        }
        #expect(sequences.allSatisfy { $0 == [.half, .closed, .half, .open] })
        let gaps = zip(starts.dropFirst(), starts).map { $0 - $1 }
        let doubles = gaps.filter { $0 < 1 }.count
        let singles = gaps.filter { $0 >= 1 }
        #expect(
            singles.allSatisfy { ($0 >= 4.0 + 0.18 - 0.01 && $0 <= 9.0 + 0.5) || ($0 >= 12.0 && $0 <= 16.0 + 0.5) })
        let ratio = Double(doubles) / Double(max(1, singles.count))
        #expect(ratio > 0.07 && ratio < 0.25)
    }

    @Test("Ears twitch at most ±4° for 280 ms after 6–14 s of stillness; never at night")
    func earSchedule() {
        var schedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: day), seed: 7)
        var maxAngle = 0.0
        var twitchStarts: [Double] = []
        var wasMoving = false
        for step in 0..<(600 * 100) {
            let time = Double(step) / 100
            let frame = schedule.sample(at: time)
            let angle = max(abs(frame.earLeftDegrees), abs(frame.earRightDegrees))
            maxAngle = max(maxAngle, angle)
            let isMoving = angle > 0.001
            if isMoving && !wasMoving && time - (twitchStarts.last ?? -10) > 1 { twitchStarts.append(time) }
            wasMoving = isMoving
        }
        #expect(maxAngle <= 4.0 && maxAngle > 1.5)
        let gaps = zip(twitchStarts.dropFirst(), twitchStarts).map { $0 - $1 }
        #expect(!gaps.isEmpty && gaps.allSatisfy { $0 >= 6.0 && $0 <= 14.5 })

        var nightSchedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: night), seed: 7)
        let anyNightTwitch = (0..<6_000).contains { step in
            let frame = nightSchedule.sample(at: Double(step) / 10)
            return frame.earLeftDegrees != 0 || frame.earRightDegrees != 0
        }
        #expect(!anyNightTwitch)
    }

    @Test("Tap: happy eyes + ear wiggle by day, slower breath only at night, nothing under Reduce Motion")
    func tapReaction() {
        var schedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: day), seed: 1)
        _ = schedule.sample(at: 0.5)
        schedule.tap(at: 0.5, conditions: day)
        #expect(schedule.sample(at: 0.6).eyes == .happy)
        let wiggle = schedule.sample(at: 0.5 + 0.08 + 0.07)
        #expect(wiggle.earLeftDegrees != 0 && wiggle.earRightDegrees != 0)
        #expect(schedule.sample(at: 0.5 + 0.29).eyes != .happy)

        var nightSchedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: night), seed: 1)
        _ = nightSchedule.sample(at: 0)
        nightSchedule.tap(at: 0, conditions: night)
        #expect(nightSchedule.sample(at: 0.1).eyes != .happy)
        let slowPeak = nightSchedule.sample(at: 5.9 * 1.4 / 2).bellySwell
        #expect(abs(slowPeak - 0.009) < 0.0005)
    }

    @Test("Witness: feed/diaper commits only, fresh only; 2.5° + blush by day, 1.2° no blush at night")
    func witness() {
        let now = date(hour: 12)
        #expect(
            MascotDirector.reaction(toCommitted: .feed, createdAt: now.addingTimeInterval(-1), now: now) == .witness)
        #expect(MascotDirector.reaction(toCommitted: .diaper, createdAt: now, now: now) == .witness)
        #expect(MascotDirector.reaction(toCommitted: .sleep, createdAt: now, now: now) == nil)
        #expect(MascotDirector.reaction(toCommitted: .feed, createdAt: now.addingTimeInterval(-30), now: now) == nil)
        #expect(MascotDirector.witness(conditions: day)?.tiltDegrees == 2.5)
        #expect(MascotDirector.witness(conditions: night)?.blush == false)
        #expect(MascotDirector.witness(conditions: MascotConditions(isNightCalm: false, reduceMotion: true)) == nil)

        var schedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: day), seed: 3)
        schedule.witness(at: 0, conditions: day)
        let peak = schedule.sample(at: 0.8)
        #expect(abs(peak.headTiltDegrees - 2.5) < 0.01 && peak.blushOpacity > 0.4)
        #expect(schedule.sample(at: 1.7).headTiltDegrees == 0)
    }

    @Test("Curl only on a fresh sleep start; morning wave once per day 07–10, never at night")
    func curlAndWaveEligibility() {
        let now = date(hour: 8)
        #expect(MascotDirector.shouldCurl(sleepStartedAt: now.addingTimeInterval(-1), now: now))
        #expect(!MascotDirector.shouldCurl(sleepStartedAt: now.addingTimeInterval(-600), now: now))
        #expect(
            MascotDirector.shouldWaveThisMorning(now: now, timeZone: belgrade, lastWaveDayKey: nil, conditions: day))
        let today = MascotDirector.dayKey(now, timeZone: belgrade)
        #expect(
            !MascotDirector.shouldWaveThisMorning(now: now, timeZone: belgrade, lastWaveDayKey: today, conditions: day))
        #expect(
            MascotDirector.shouldWaveThisMorning(
                now: date(hour: 9, day: 2), timeZone: belgrade, lastWaveDayKey: today, conditions: day))
        #expect(
            !MascotDirector.shouldWaveThisMorning(
                now: date(hour: 10), timeZone: belgrade, lastWaveDayKey: nil, conditions: day))
        #expect(
            !MascotDirector.shouldWaveThisMorning(now: now, timeZone: belgrade, lastWaveDayKey: nil, conditions: night))
    }

    @Test("Clip contract: 12 fps, R4b frame counts and names, night rules, Reduce Motion crossfade")
    func clipContract() {
        #expect(MascotClip.curl.frameCount == 37 && MascotClip.wake.frameCount == 30)
        #expect(abs(MascotClip.curl.durationSeconds - 37.0 / 12.0) < 1e-9)
        #expect(MascotClip.curl.frameName(index: 3, night: true) == "mascot_clip_curl_night_03")
        #expect(MascotClip.wake.frameName(index: 29, night: false) == "mascot_clip_wake_day_29")
        #expect(MascotClip.wake.frameName(index: 0, night: true) == nil)
        #expect(MascotClip.curl.frameName(index: 37, night: false) == nil)
        #expect(MascotClip.curl.endStill == .sleeping && MascotClip.wake.endStill == .idle)

        #expect(MascotTransition.resolve(.curl, conditions: night) == .clip(.curl, night: true))
        #expect(MascotTransition.resolve(.wake, conditions: night) == .crossfade(seconds: 0.16))
        #expect(MascotTransition.resolve(.wake, conditions: day) == .clip(.wake, night: false))
        let reduce = MascotConditions(isNightCalm: false, reduceMotion: true)
        #expect(MascotTransition.resolve(.curl, conditions: reduce) == .crossfade(seconds: 0.16))
    }

    @Test("Clip playhead crossfades 160 ms at both ends, eases the curled size, and ends on the still")
    func clipPlayhead() {
        let first = MascotClipPlayhead.at(.wake, elapsed: 0)
        #expect(first.frameIndex == 0 && first.stillOpacity == 1 && !first.stillIsEnd)
        #expect(abs(first.frameMatch.scale - 1.195) < 1e-9 && abs(first.frameMatch.offsetY - 0.0306) < 1e-9)

        let middle = MascotClipPlayhead.at(.wake, elapsed: 1.2)
        #expect(middle.frameIndex == 14 && middle.stillOpacity == 0 && middle.frameMatch.scale == 1)

        let duration = MascotClip.curl.durationSeconds
        let nearEnd = MascotClipPlayhead.at(.curl, elapsed: duration - 0.001)
        #expect(nearEnd.frameIndex == 36 && nearEnd.stillIsEnd && nearEnd.stillOpacity > 0.99)
        #expect(abs(nearEnd.frameMatch.scale - 1.1993) < 0.001)

        let done = MascotClipPlayhead.at(.curl, elapsed: duration + 2)
        #expect(done.isFinished && done.stillOpacity == 1)
    }

    @Test("After a long pause the schedule restarts instead of draining a backlog of blinks and twitches")
    func longPauseRestartsSchedule() {
        var schedule = MascotRigSchedule(policy: MascotDirector.policy(for: .idle, conditions: day), seed: 11)
        _ = schedule.sample(at: 1)
        let resume = 8 * 3_600.0
        var blinked = false
        var twitched = false
        var time = resume
        while time < resume + 20 {
            let frame = schedule.sample(at: time)
            blinked = blinked || frame.eyes != .open
            twitched = twitched || frame.earLeftDegrees != 0 || frame.earRightDegrees != 0
            time += 1.0 / 30.0
        }
        #expect(blinked && twitched)
    }

    @Test("Wake plays only for a live sleep stop, not for a backfilled sleep")
    func liveSleepStopOnly() {
        let now = date(hour: 16)
        #expect(MascotDirector.isLiveSleepStop(endedAt: now.addingTimeInterval(-1), createdAt: now))
        #expect(!MascotDirector.isLiveSleepStop(endedAt: now.addingTimeInterval(-5_400), createdAt: now))
    }
}
