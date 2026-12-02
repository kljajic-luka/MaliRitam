import Foundation
import RhythmDomain
import RhythmStorage
import Testing

@Suite("Home Live Timer Ordering")
struct HomeLiveTimerOrderingTests {
    @Test("Sleep started before feed puts feed on top (primary) and sleep below (secondary)")
    func sleepStartedFirstPutsFeedOnTop() {
        let sleepStart = Date(timeIntervalSince1970: 1_795_833_900)
        let feedStart = sleepStart.addingTimeInterval(20 * 60)
        let slots = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: sleepStart, feedStartedAt: feedStart)
        #expect(slots == [.init(kind: .feed, isPrimary: true), .init(kind: .sleep, isPrimary: false)])
    }

    @Test("Feed started before sleep puts sleep on top (primary) and feed below (secondary)")
    func feedStartedFirstPutsSleepOnTop() {
        let feedStart = Date(timeIntervalSince1970: 1_795_833_900)
        let sleepStart = feedStart.addingTimeInterval(15 * 60)
        let slots = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: sleepStart, feedStartedAt: feedStart)
        #expect(slots == [.init(kind: .sleep, isPrimary: true), .init(kind: .feed, isPrimary: false)])
    }

    @Test("Simultaneous start breaks tie deterministically (sleep primary, feed secondary)")
    func simultaneousStartBreaksTieDeterministically() {
        let sameStart = Date(timeIntervalSince1970: 1_795_833_900)
        let slots = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: sameStart, feedStartedAt: sameStart)
        #expect(slots == [.init(kind: .sleep, isPrimary: true), .init(kind: .feed, isPrimary: false)])
    }

    @Test("Single running timer is primary; stopping one promotes the remaining timer")
    func singleTimerAndOneStops() {
        let start = Date(timeIntervalSince1970: 1_795_833_900)
        #expect(HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: nil, feedStartedAt: nil).isEmpty)
        #expect(
            HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: start, feedStartedAt: nil)
                == [.init(kind: .sleep, isPrimary: true)]
        )
        #expect(
            HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: nil, feedStartedAt: start)
                == [.init(kind: .feed, isPrimary: true)]
        )
    }

    @Test("Night Calm tonal button resolver toggles at 06:59 vs 07:01 and 20:59 vs 21:00")
    func nightTonalButtonBoundaryResolution() throws {
        let belgrade = try #require(TimeZone(identifier: "Europe/Belgrade"))
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = belgrade
        let d0659 = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 6, minute: 59)))
        let d0701 = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 7, minute: 1)))
        let d2059 = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 20, minute: 59)))
        let d2100 = try #require(cal.date(from: DateComponents(year: 2026, month: 11, day: 28, hour: 21, minute: 0)))

        #expect(HomeLiveTimerOrdering.usesNightTonalMainButton(date: d0659, timeZone: belgrade, resolvedTheme: .night))
        #expect(!HomeLiveTimerOrdering.usesNightTonalMainButton(date: d0701, timeZone: belgrade, resolvedTheme: .night))
        #expect(!HomeLiveTimerOrdering.usesNightTonalMainButton(date: d2059, timeZone: belgrade, resolvedTheme: .night))
        #expect(HomeLiveTimerOrdering.usesNightTonalMainButton(date: d2100, timeZone: belgrade, resolvedTheme: .night))
        #expect(!HomeLiveTimerOrdering.usesNightTonalMainButton(date: d0659, timeZone: belgrade, resolvedTheme: .day))
    }

    @Test("Discarded multi-side paused nursing and tagged sleep timers restore losslessly on Undo")
    func losslessTimerRestoreAfterDiscard() async throws {
        let belgrade = try #require(TimeZone(identifier: "Europe/Belgrade"))
        let start = Date(timeIntervalSince1970: 1_795_833_900)
        let clock = FixedClock(now: start.addingTimeInterval(900), timeZone: belgrade)
        let repo = InMemoryFallbackRepository()
        let service = EventService(repository: repo, clock: clock)

        let sleepDraft = try await service.startSleepTimer(startedAtUtc: start, tags: [.crib])
        _ = try await service.discardSleepTimer()
        #expect(try await repo.fetchActiveSleepDraft() == nil)
        try await service.restoreSleepTimer(sleepDraft)
        let restoredSleep = try #require(try await repo.fetchActiveSleepDraft())
        #expect(restoredSleep == sleepDraft)

        _ = try await service.startFeedTimer(side: .left, startedAtUtc: start)
        _ = try await service.switchFeedTimerSide(to: .right)
        let pausedFeed = try await service.togglePauseFeedTimer()
        _ = try await service.discardFeedTimer()
        #expect(try await repo.fetchActiveFeedDraft() == nil)
        try await service.restoreFeedTimer(pausedFeed)
        let restoredFeed = try #require(try await repo.fetchActiveFeedDraft())
        #expect(restoredFeed == pausedFeed)
        #expect(restoredFeed.isPaused)
        #expect(restoredFeed.activeSide == .right)
        #expect(restoredFeed.leftAccumulatedSeconds == 900)
    }

    @Test("Layout density switches to compactDual only when both sleep and feed timers run simultaneously")
    func layoutDensitySwitchesOnlyForDualTimers() {
        let sleepStart = Date(timeIntervalSince1970: 1_795_833_900)
        let feedStart = sleepStart.addingTimeInterval(15 * 60)

        let emptySlots = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: nil, feedStartedAt: nil)
        let sleepOnly = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: sleepStart, feedStartedAt: nil)
        let feedOnly = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: nil, feedStartedAt: feedStart)
        let dualSlots = HomeLiveTimerOrdering.orderedSlots(sleepStartedAt: sleepStart, feedStartedAt: feedStart)

        #expect(HomeLiveTimerOrdering.layoutDensity(for: emptySlots) == .standard)
        #expect(HomeLiveTimerOrdering.layoutDensity(for: sleepOnly) == .standard)
        #expect(HomeLiveTimerOrdering.layoutDensity(for: feedOnly) == .standard)

        let dualDensity = HomeLiveTimerOrdering.layoutDensity(for: dualSlots)
        #expect(dualDensity == .compactDual)
        #expect(dualDensity.isCompactDual)
        #expect(!dualDensity.showsHeroMascot)
        #expect(!HomeLiveTimerDensity.standard.isCompactDual)
        #expect(HomeLiveTimerDensity.standard.showsHeroMascot)
    }

    @Test("Digit scale steps down cleanly in compactDual while preserving primary vs secondary hierarchy")
    func digitScalePreservesHierarchyInStandardAndCompactDual() {
        #expect(HomeLiveTimerOrdering.digitScale(isPrimary: true, density: .standard) == .large)
        #expect(HomeLiveTimerOrdering.digitScale(isPrimary: false, density: .standard) == .medium)
        #expect(HomeLiveTimerOrdering.digitScale(isPrimary: true, density: .compactDual) == .medium)
        #expect(HomeLiveTimerOrdering.digitScale(isPrimary: false, density: .compactDual) == .compact)
    }
}
