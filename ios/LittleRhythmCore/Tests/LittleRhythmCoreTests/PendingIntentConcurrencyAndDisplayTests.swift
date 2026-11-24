import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("PendingIntentOps Nursing Replay, Concurrency & Lock-Screen Timer Math")
struct PendingIntentConcurrencyAndDisplayTests {
    private func utcDate(year: Int, month: Int, day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = SyntheticFixtures.gmtTZ
        let components = DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)
        return try #require(calendar.date(from: components))
    }

    private func enqueueMultiStepNursingOps(
        into spool: PendingIntentSpool,
        clock: TestClock
    ) async throws -> PendingIntentOp {
        clock.advance(by: 480)
        try await spool.append(
            PendingIntentOp(
                kind: .switchBreastSide,
                queuedAtUtc: clock.now,
                enteredTimeZoneId: clock.timeZone.identifier,
                monotonicSample: clock.monotonicSample(),
                breastSide: .right
            )
        )
        clock.advance(by: 360)
        try await spool.append(
            PendingIntentOp(
                kind: .togglePauseFeed,
                queuedAtUtc: clock.now,
                enteredTimeZoneId: clock.timeZone.identifier,
                monotonicSample: clock.monotonicSample()
            )
        )
        clock.advance(by: 120)
        try await spool.append(
            PendingIntentOp(
                kind: .togglePauseFeed,
                queuedAtUtc: clock.now,
                enteredTimeZoneId: clock.timeZone.identifier,
                monotonicSample: clock.monotonicSample()
            )
        )
        clock.advance(by: 240)
        let stopFeedOp = PendingIntentOp(
            kind: .stopFeed,
            queuedAtUtc: clock.now,
            enteredTimeZoneId: clock.timeZone.identifier,
            monotonicSample: clock.monotonicSample()
        )
        try await spool.append(stopFeedOp)
        return stopFeedOp
    }

    @Test(
        "Multi-step locked nursing sequence (switchSide -> pause -> resume -> stopFeed) replays accurately and idempotently"
    )
    func multiStepLockedNursingReplayAndCrashIdempotency() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let spool = PendingIntentSpool.shared(for: spoolURL)
        let start = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 0)
        let clock = TestClock(
            now: start,
            timeZone: SyntheticFixtures.belgradeTZ,
            bootSessionId: "boot-feed-1",
            monotonicSeconds: 5_000.0
        )
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let service = EventService(repository: store, clock: clock, intentSpool: spool)

        _ = try await service.startFeedTimer(side: .left)
        let stopFeedOp = try await enqueueMultiStepNursingOps(into: spool, clock: clock)
        let rawSpoolSnapshot = try Data(contentsOf: spoolURL)
        clock.advance(by: 7_200)

        #expect(try await service.replayPendingIntentSpool() == 4)
        let savedFeed = try #require(try await store.fetchEvent(id: stopFeedOp.id, includeDeleted: false))
        if case .feed(let details) = savedFeed.payload {
            #expect(details.breastSide == .both)
            #expect(details.leftDurationSeconds == 480)
            #expect(details.rightDurationSeconds == 600)
        } else {
            Issue.record("Expected breastfeed payload")
        }

        try rawSpoolSnapshot.write(to: spoolURL)
        #expect(try await service.replayPendingIntentSpool() == 0)
        #expect(try await service.fetchHistory(kind: .feed).count == 1)
    }

    @Test("Spooled Lock Screen nursing side switches and pause/resume cycles never double-count elapsed time")
    func spooledLockScreenTimerStateNeverDoubleCountsAcrossSwitchesAndPauses() throws {
        let start = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 0)
        var state = FeedLiveActivityTimerState(
            activeSide: .left,
            isPaused: false,
            timerAnchorUtc: start,
            pausedElapsedSeconds: 0,
            leftSeconds: 0,
            rightSeconds: 0
        )

        // 5m (300s) on Left -> switch to Right -> 3m (180s) on Right -> switch back to Left.
        let fiveMin = start.addingTimeInterval(300)
        state = state.switchingSide(at: fiveMin, targetSide: .right)
        #expect(state.leftSeconds == 300)
        #expect(state.rightSeconds == 0)
        #expect(state.pausedElapsedSeconds == 0)

        let eightMin = start.addingTimeInterval(480)
        state = state.switchingSide(at: eightMin, targetSide: .left)
        #expect(state.leftSeconds == 300)
        #expect(state.rightSeconds == 180)
        #expect(state.pausedElapsedSeconds == 300)
        #expect(state.timerAnchorUtc == eightMin.addingTimeInterval(-300))

        // 2m (120s) more on Left (420s total, NOT 300 + 420 = 720s!) -> pause -> wait 60s -> resume -> 60s -> switch Right.
        let tenMin = start.addingTimeInterval(600)
        state = state.togglingPause(at: tenMin)
        #expect(state.isPaused)
        #expect(state.leftSeconds == 420)
        #expect(state.pausedElapsedSeconds == 420)

        let elevenMin = start.addingTimeInterval(660)
        state = state.togglingPause(at: elevenMin)
        #expect(!state.isPaused)
        #expect(state.timerAnchorUtc == elevenMin.addingTimeInterval(-420))

        let twelveMin = start.addingTimeInterval(720)
        state = state.switchingSide(at: twelveMin, targetSide: .right)
        #expect(state.leftSeconds == 480)
        #expect(state.rightSeconds == 180)
        #expect(state.pausedElapsedSeconds == 180)
        #expect(state.timerAnchorUtc == twelveMin.addingTimeInterval(-180))
    }

    @Test(
        "Concurrent multi-instance append and replayPendingIntentSpool preserve every operation without loss or duplication"
    )
    func concurrentAppendAndReplayAcrossSeparateInstancesNeverDropsOperations() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let spoolURL = DatabaseLocator.pendingIntentSpoolURL(forDatabaseURL: dbURL)
        let base = try utcDate(year: 2026, month: 11, day: 24, hour: 3, minute: 0)
        let clock = TestClock(now: base.addingTimeInterval(3_600), timeZone: SyntheticFixtures.belgradeTZ)
        let store = try SQLiteEventStore(databaseURL: dbURL)
        let replaySpool = PendingIntentSpool(fileURL: spoolURL)
        let service = EventService(repository: store, clock: clock, intentSpool: replaySpool)

        let expectedOps = (0..<24).map { index in
            PendingIntentOp(
                kind: index.isMultiple(of: 2) ? .logFeed : .logDiaper,
                queuedAtUtc: base.addingTimeInterval(TimeInterval(index * 15)),
                enteredTimeZoneId: "Europe/Belgrade",
                feedMethod: index.isMultiple(of: 2) ? .breast : nil,
                diaperType: index.isMultiple(of: 2) ? nil : .wet
            )
        }

        try await withThrowingTaskGroup(of: Void.self) { group in
            for item in expectedOps {
                group.addTask {
                    // Deliberately allocate separate actor instances to exercise POSIX flock serialization.
                    let separateInstance = PendingIntentSpool(fileURL: spoolURL)
                    try await separateInstance.append(item)
                }
            }
            group.addTask {
                for _ in 0..<8 {
                    _ = try await service.replayPendingIntentSpool()
                }
            }
            try await group.waitForAll()
        }

        _ = try await service.replayPendingIntentSpool()
        let savedEvents = try await service.fetchHistory(kind: nil)
        #expect(savedEvents.count == expectedOps.count)
        #expect(Set(savedEvents.map(\.id)) == Set(expectedOps.map(\.id)))
        #expect(!FileManager.default.fileExists(atPath: spoolURL.path))
    }
}
