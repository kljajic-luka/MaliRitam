import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Monotonic Active Timers & Reboot/DST Resilience")
struct MonotonicActiveTimerTests {
    private func utcDate(year: Int, month: Int, day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SyntheticFixtures.gmtTZ
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: components))
    }

    @Test("SystemMonotonicClock returns valid anonymous boot-session UUID and continuous uptime")
    func systemMonotonicClockProvidesValidSample() throws {
        let sample1 = try #require(SystemMonotonicClock.currentSample())
        #expect(!sample1.bootSessionId.isEmpty)
        #expect(sample1.continuousSeconds >= 0)
        #expect(sample1.continuousSeconds.isFinite)

        let sample2 = try #require(SystemMonotonicClock.currentSample())
        #expect(sample2.bootSessionId == sample1.bootSessionId)
        #expect(sample2.continuousSeconds >= sample1.continuousSeconds)
    }

    @Test("Active sleep timer resists backward NTP wall-clock jump during 3 a.m. nap and commits exact duration")
    func sleepTimerResistsBackwardWallClockJump() async throws {
        let startWall = try utcDate(year: 2026, month: 11, day: 21, hour: 2, minute: 0)
        let clock = TestClock(
            now: startWall,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-session-A",
            monotonicSeconds: 10_000.0
        )
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let draft = try await service.startSleepTimer(tags: [.crib])
        #expect(draft.bootSessionId == "boot-session-A")
        #expect(draft.startedMonotonicSeconds == 10_000.0)

        // Baby sleeps 30 real minutes, then NTP pulls wall clock backward by 45 minutes.
        clock.advance(by: 1800)
        clock.jumpWallClock(by: -2700)

        let sample = clock.monotonicSample()
        #expect(draft.hasValidMonotonicAnchor(for: sample))
        #expect(draft.hasClockRollback(at: clock.now, monotonic: sample) == false)
        #expect(abs(draft.elapsedSeconds(at: clock.now, monotonic: sample) - 1800.0) < 0.01)

        // Stopping must succeed and preserve the true 30-minute duration without failing future/order validation.
        let saved = try await service.stopSleepTimer()
        let duration = try #require(saved.sleepDurationSeconds)
        #expect(abs(duration - 1800.0) < 0.01)
        #expect(saved.occurredAtUtc <= clock.now)
        if case .sleep(let details) = saved.payload {
            #expect(details.endedAtUtc <= clock.now)
            #expect(details.tags == [.crib])
        } else {
            Issue.record("Expected sleep event payload")
        }
    }

    @Test("Active sleep timer resists forward wall-clock jump and does not inflate committed duration")
    func sleepTimerResistsForwardWallClockJump() async throws {
        let startWall = try utcDate(year: 2026, month: 11, day: 21, hour: 2, minute: 0)
        let clock = TestClock(
            now: startWall,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-session-A",
            monotonicSeconds: 5_000.0
        )
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let draft = try await service.startSleepTimer()

        // Baby sleeps 45 real minutes while device wall clock jumps forward +2 hours.
        clock.advance(by: 2700)
        clock.jumpWallClock(by: 7200)

        let sample = clock.monotonicSample()
        #expect(abs(draft.elapsedSeconds(at: clock.now, monotonic: sample) - 2700.0) < 0.01)

        let saved = try await service.stopSleepTimer()
        let duration = try #require(saved.sleepDurationSeconds)
        #expect(abs(duration - 2700.0) < 0.01)
        #expect(saved.occurredAtUtc == startWall)
    }

    @Test("Active sleep timer falls back cleanly to startedAtUtc after device reboot or imported draft")
    func sleepTimerRebootAndLegacyFallback() async throws {
        let startWall = try utcDate(year: 2026, month: 11, day: 21, hour: 1, minute: 0)
        let clock = TestClock(
            now: startWall,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-before-reboot",
            monotonicSeconds: 20_000.0
        )
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            let service = EventService(repository: store, clock: clock)
            _ = try await service.startSleepTimer(tags: [.stroller])
        }

        // Advance 2 real hours and simulate a device reboot (new boot UUID, monotonic counter reset).
        clock.advance(by: 7200)
        clock.simulateReboot(newBootSessionId: "boot-after-reboot", resetMonotonicTo: 42.0)

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        let reloaded = try #require(try await reopened.fetchActiveSleepDraft())
        #expect(reloaded.bootSessionId == "boot-before-reboot")
        #expect(reloaded.startedMonotonicSeconds == 20_000.0)

        let postRebootSample = clock.monotonicSample()
        #expect(!reloaded.hasValidMonotonicAnchor(for: postRebootSample))
        #expect(abs(reloaded.elapsedSeconds(at: clock.now, monotonic: postRebootSample) - 7200.0) < 0.01)

        let service = EventService(repository: reopened, clock: clock)
        let saved = try await service.stopSleepTimer()
        let duration = try #require(saved.sleepDurationSeconds)
        #expect(abs(duration - 7200.0) < 0.01)
    }

    @Test("Sleep tag toggle preserves monotonic anchor while explicit start-time edit re-anchors")
    func sleepTagToggleAndStartEditReanchoring() async throws {
        let startWall = try utcDate(year: 2026, month: 11, day: 21, hour: 2, minute: 30)
        let clock = TestClock(
            now: startWall,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-edit",
            monotonicSeconds: 8_000.0
        )
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        _ = try await service.startSleepTimer()
        clock.advance(by: 600)
        clock.jumpWallClock(by: -900)

        // Tag-only edit must keep the original monotonic anchor intact.
        let tagged = try await service.updateActiveSleepDraft(startedAtUtc: startWall, tags: [.contact])
        #expect(tagged.startedMonotonicSeconds == 8_000.0)
        #expect(abs(tagged.elapsedSeconds(at: clock.now, monotonic: clock.monotonicSample()) - 600.0) < 0.01)

        // Explicit start edit to 15 minutes before current wall clock re-anchors monotonic start.
        let editedStart = clock.now.addingTimeInterval(-900)
        let reanchored = try await service.updateActiveSleepDraft(startedAtUtc: editedStart, tags: [.contact])
        #expect(abs(reanchored.elapsedSeconds(at: clock.now, monotonic: clock.monotonicSample()) - 900.0) < 0.01)
    }

    @Test("Dual-side breastfeeding timer resists backward and forward wall-clock jumps across side switches")
    func feedTimerResistsWallClockJumpsAcrossSideSwitches() async throws {
        let startWall = try utcDate(year: 2026, month: 11, day: 21, hour: 3, minute: 0)
        let clock = TestClock(
            now: startWall,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-feed-1",
            monotonicSeconds: 12_000.0
        )
        let store = try SQLiteEventStore(inMemory: true)
        let service = EventService(repository: store, clock: clock)

        let started = try await service.startFeedTimer(side: .left)
        #expect(started.bootSessionId == "boot-feed-1")
        #expect(started.lastResumedMonotonicSeconds == 12_000.0)

        // Left side runs 180s while wall clock jumps backward -1200s.
        clock.advance(by: 180)
        clock.jumpWallClock(by: -1200)
        let switched = try await service.switchFeedTimerSide(to: .right)
        #expect(switched.leftAccumulatedSeconds == 180)
        #expect(switched.rightAccumulatedSeconds == 0)

        // Right side runs 240s while wall clock jumps forward +3600s.
        clock.advance(by: 240)
        clock.jumpWallClock(by: 3600)
        let paused = try await service.togglePauseFeedTimer()
        #expect(paused.isPaused)
        #expect(paused.leftAccumulatedSeconds == 180)
        #expect(paused.rightAccumulatedSeconds == 240)

        // Pause lasts 90s; wall clock jumps backward -3000s before resume.
        clock.advance(by: 90)
        clock.jumpWallClock(by: -3000)
        let resumed = try await service.togglePauseFeedTimer()
        #expect(!resumed.isPaused)

        // Right side runs 60 more seconds, then stop.
        clock.advance(by: 60)
        let saved = try await service.stopFeedTimer()
        if case .feed(let details) = saved.payload {
            #expect(details.breastSide == .both)
            #expect(details.leftDurationSeconds == 180)
            #expect(details.rightDurationSeconds == 300)
            if let ended = details.endedAtUtc {
                #expect(ended >= saved.occurredAtUtc)
                #expect(ended <= clock.now)
            }
        } else {
            Issue.record("Expected feed event payload")
        }
    }

    @Test("Active breastfeeding timer falls back cleanly to lastResumedAtUtc after reboot")
    func feedTimerRebootFallback() async throws {
        let startWall = try utcDate(year: 2026, month: 11, day: 21, hour: 4, minute: 0)
        let clock = TestClock(
            now: startWall,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-old",
            monotonicSeconds: 4_000.0
        )
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            let service = EventService(repository: store, clock: clock)
            _ = try await service.startFeedTimer(side: .right)
        }

        clock.advance(by: 300)
        clock.simulateReboot(newBootSessionId: "boot-new", resetMonotonicTo: 20.0)

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        let draft = try #require(try await reopened.fetchActiveFeedDraft())
        let counts = draft.elapsedSeconds(at: clock.now, monotonic: clock.monotonicSample())
        #expect(counts == (left: 0, right: 300, total: 300))
    }

    @Test("Active sleep and nursing timers stay exact across EU and US spring-forward and fall-back DST")
    func activeTimersAcrossEuAndUsDstTransitions() async throws {
        let scenarios: [(String, TimeZone, Date, TimeInterval)] = [
            // Europe/Belgrade spring-forward (2026-03-29 02:00 CET -> 03:00 CEST): 00:30 UTC -> 02:30 UTC = 2h
            (
                "EU spring", SyntheticFixtures.belgradeTZ,
                try utcDate(year: 2026, month: 3, day: 29, hour: 0, minute: 30), 7200
            ),
            // Europe/Belgrade fall-back (2026-10-25 03:00 CEST -> 02:00 CET): 00:30 UTC -> 02:30 UTC = 2h
            (
                "EU fall", SyntheticFixtures.belgradeTZ,
                try utcDate(year: 2026, month: 10, day: 25, hour: 0, minute: 30), 7200
            ),
            // America/New_York spring-forward (2026-03-08 02:00 EST -> 03:00 EDT): 06:30 UTC -> 08:30 UTC = 2h
            (
                "US spring", SyntheticFixtures.newYorkTZ,
                try utcDate(year: 2026, month: 3, day: 8, hour: 6, minute: 30), 7200
            ),
            // America/New_York fall-back (2026-11-01 02:00 EDT -> 01:00 EST): 05:30 UTC -> 07:30 UTC = 2h
            (
                "US fall", SyntheticFixtures.newYorkTZ, try utcDate(year: 2026, month: 11, day: 1, hour: 5, minute: 30),
                7200
            ),
        ]

        for (_, timeZone, startUtc, durationSeconds) in scenarios {
            let clock = TestClock(
                now: startUtc,
                timeZone: timeZone,
                bootSessionId: "boot-dst",
                monotonicSeconds: 1_000.0
            )
            let store = try SQLiteEventStore(inMemory: true)
            let service = EventService(repository: store, clock: clock)

            _ = try await service.startSleepTimer()
            _ = try await service.startFeedTimer(side: .left)

            clock.advance(by: durationSeconds)

            let sleepEvent = try await service.stopSleepTimer()
            let savedSleepSeconds = try #require(sleepEvent.sleepDurationSeconds)
            #expect(abs(savedSleepSeconds - durationSeconds) < 0.01)

            let feedEvent = try await service.stopFeedTimer()
            if case .feed(let details) = feedEvent.payload {
                #expect(details.leftDurationSeconds == Int(durationSeconds))
                #expect(details.rightDurationSeconds == 0)
            } else {
                Issue.record("Expected feed payload")
            }
        }
    }
}
