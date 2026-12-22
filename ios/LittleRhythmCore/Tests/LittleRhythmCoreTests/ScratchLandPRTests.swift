import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Scratch: land-pr proof, never merged")
struct ScratchLandPRTests {
    @Test("A bottle keeps its volume in ml through save, edit and reopen, also for an ounce profile")
    func bottleKeepsVolume() async throws {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        defer { try? FileManager.default.removeItem(at: dir) }

        let fedAt = SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 3, minute: 5)
        let bottle = SyntheticFixtures.makeEvent(
            occurredAtUtc: fedAt,
            payload: .feed(FeedDetails(method: .bottle, bottleContent: .formula, volumeMl: 120))
        )

        do {
            let store = try SQLiteEventStore(databaseURL: dbURL)
            _ = try await store.saveBabyProfile(BabyProfile(volumeUnit: .oz))
            try await store.saveNewEvent(bottle)
            #expect(try await savedVolume(in: store) == 120)

            var edited = bottle
            edited.payload = .feed(FeedDetails(method: .bottle, bottleContent: .formula, volumeMl: 135))
            edited.updatedAtUtc = fedAt.addingTimeInterval(60)
            _ = try await store.updateEvent(edited)
        }

        let reopened = try SQLiteEventStore(databaseURL: dbURL)
        #expect(try await savedVolume(in: reopened) == 135)
    }

    private func savedVolume(in store: SQLiteEventStore) async throws -> Int? {
        let events = try await store.fetchActiveEvents()
        #expect(events.count == 1)
        guard case .feed(let details) = events.first?.payload else { return nil }
        return details.volumeMl
    }
}
