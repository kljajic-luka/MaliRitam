import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Widget quick-log & projection staleness (R8b, ADR-036)")
struct WidgetQuickLogTests {
    private let startDate = SyntheticFixtures.date(
        in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 1, hour: 3, minute: 0)

    private func makeServices(
        count: Int, widgetURL: URL? = nil
    ) async throws -> (TestClock, [EventService]) {
        let clock = TestClock(now: startDate)
        let store = try SQLiteEventStore(inMemory: true)
        let services = (0..<count).map { _ in
            EventService(
                repository: store, clock: clock,
                widgetProjectionStore: widgetURL.map { WidgetProjectionStore(fileURL: $0) })
        }
        return (clock, services)
    }

    @Test("Two concurrent widget feed taps through the gate log exactly one feed")
    func concurrentTapsLogOnce() async throws {
        let (_, services) = try await makeServices(count: 2)
        let gate = WidgetQuickLogGate()
        let first = services[0]
        let second = services[1]
        async let outcomeA = gate.run { try await first.widgetQuickLog(.feed) }
        async let outcomeB = gate.run { try await second.widgetQuickLog(.feed) }
        let outcomes = try await [outcomeA, outcomeB]
        #expect(outcomes.filter { $0 == .logged }.count == 1)
        #expect(outcomes.filter { $0 == .skippedRepeat }.count == 1)
        #expect(try await first.fetchHistory(kind: .feed).count == 1)
    }

    @Test("A diaper tap after 61 s logs again; within 60 s it is skipped")
    func diaperRepeatWindow() async throws {
        let (clock, services) = try await makeServices(count: 1)
        let service = services[0]
        #expect(try await service.widgetQuickLog(.diaper) == .logged)
        clock.setNow(startDate.addingTimeInterval(30))
        #expect(try await service.widgetQuickLog(.diaper) == .skippedRepeat)
        clock.setNow(startDate.addingTimeInterval(91))
        #expect(try await service.widgetQuickLog(.diaper) == .logged)
        #expect(try await service.fetchHistory(kind: .diaper).count == 2)
    }

    @Test("A timed nursing feed counts from its end: tapping Hranjenje right after is a repeat")
    func timedFeedEndCountsAsRecent() async throws {
        let (clock, services) = try await makeServices(count: 1)
        let service = services[0]
        _ = try await service.logFeed(
            offset: .minutesAgo(15),
            details: FeedDetails(method: .breast, breastSide: .left, leftDurationSeconds: 15 * 60))
        clock.setNow(startDate.addingTimeInterval(5))
        #expect(try await service.widgetQuickLog(.feed) == .skippedRepeat)
    }

    @Test("Discarding a plain sleep timer clears the widget's running sleep")
    func discardClearsRunningSleep() async throws {
        let (dir, widgetURL) = SyntheticFixtures.makeTempDatabaseURL(fileName: "WidgetProjection.json")
        defer { try? FileManager.default.removeItem(at: dir) }
        let (_, services) = try await makeServices(count: 1, widgetURL: widgetURL)
        let service = services[0]
        try await service.savePreferences(UserPreferences(homeWidgetEnabled: true))
        _ = try await service.startSleepTimer()
        #expect(try await WidgetProjectionStore(fileURL: widgetURL).read()?.activeSleepStartedAtUtc != nil)
        _ = try await service.discardSleepTimer()
        #expect(try await WidgetProjectionStore(fileURL: widgetURL).read()?.activeSleepStartedAtUtc == nil)
    }
}
