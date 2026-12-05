import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Zajedno Draft Merge — D10 Simultaneous Timers & Safe Clear")
struct ZajednoDraftMergeTests {
    private let localBabyId = BabyProfile.defaultBabyId
    private let sharedBabyId = UUID()
    private let belgradeId = SyntheticFixtures.belgradeTZ.identifier

    @Test("D10 concurrent sleep timer keeps remote earlier start and merges tags")
    func concurrentSleepTimerRemoteEarlierWins() {
        let earlier = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 3)
        let later = earlier.addingTimeInterval(240)
        let localLater = makeSleepDraft(startedAt: later, tags: [.contact], monotonic: 500)
        let remoteEarlier = makeSleepPayload(startedAt: earlier, tags: [.crib], origin: "dev-b")

        let result = ZajednoMergePolicy.mergeSleepDraft(
            local: localLater,
            localMeta: nil,
            incoming: remoteEarlier,
            localBabyId: localBabyId,
            localDeviceId: "dev-a"
        )
        guard case .replaceLocal(let keptRemote) = result.action else {
            Issue.record("Expected remote earlier sleep draft to win")
            return
        }
        #expect(keptRemote.startedAtUtc == earlier)
        #expect(Set(keptRemote.tags) == Set([.crib, .contact]))
        #expect(result.needsReupload == true)
        #expect(result.remoteChange == .timerMerged(kind: .sleep, keptStartedAtUtc: earlier))
    }

    @Test("D10 concurrent sleep timer keeps local earlier start and requests reupload")
    func concurrentSleepTimerLocalEarlierWins() {
        let earlier = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 3)
        let later = earlier.addingTimeInterval(240)
        let localEarlier = makeSleepDraft(startedAt: earlier, tags: [.crib], monotonic: 400)
        let remoteLater = makeSleepPayload(startedAt: later, tags: [.crib], origin: "dev-b")

        let result = ZajednoMergePolicy.mergeSleepDraft(
            local: localEarlier,
            localMeta: nil,
            incoming: remoteLater,
            localBabyId: localBabyId,
            localDeviceId: "dev-a"
        )
        #expect(result.action == .keepLocal)
        #expect(result.needsReupload == true)
        #expect(result.remoteChange == .timerMerged(kind: .sleep, keptStartedAtUtc: earlier))
    }

    @Test("D10 simultaneous feed timers keep earliest start and safe-clear ignores mismatched draft")
    func concurrentFeedTimersAndSafeClear() {
        let earlier = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 4)
        let later = earlier.addingTimeInterval(180)
        let localFeed = ActiveFeedDraft(
            id: UUID(),
            babyId: localBabyId,
            startedAtUtc: later,
            enteredTimeZoneId: belgradeId,
            enteredUtcOffsetSeconds: 3600,
            activeSide: .left,
            createdAtUtc: later
        )
        let remoteEarlier = ZajednoFeedDraftPayload(
            draftId: UUID(),
            sharedBabyId: sharedBabyId,
            isActive: true,
            startedAtUtc: earlier,
            enteredTimeZoneId: belgradeId,
            enteredUtcOffsetSeconds: 3600,
            activeSide: .right,
            isPaused: false,
            lastResumedAtUtc: earlier,
            leftAccumulatedSeconds: 0,
            rightAccumulatedSeconds: 0,
            createdAtUtc: earlier,
            updatedAtUtc: earlier,
            revision: 1,
            originDeviceId: "dev-b"
        )
        let merged = ZajednoMergePolicy.mergeFeedDraft(
            local: localFeed,
            localMeta: nil,
            incoming: remoteEarlier,
            localBabyId: localBabyId,
            localDeviceId: "dev-a"
        )
        guard case .replaceLocal(let kept) = merged.action else {
            Issue.record("Expected remote earlier feed draft to win")
            return
        }
        #expect(kept.startedAtUtc == earlier)
        #expect(merged.remoteChange == .timerMerged(kind: .feed, keptStartedAtUtc: earlier))

        let staleClear = makeInactiveFeedClearPayload(updatedAt: earlier.addingTimeInterval(30))
        let clearResult = ZajednoMergePolicy.mergeFeedDraft(
            local: kept,
            localMeta: merged.updatedMeta,
            incoming: staleClear,
            localBabyId: localBabyId,
            localDeviceId: "dev-a"
        )
        #expect(clearResult.action == .keepLocal)
    }

    private func makeSleepDraft(startedAt: Date, tags: [SleepTag], monotonic: Double) -> ActiveSleepDraft {
        ActiveSleepDraft(
            id: UUID(),
            babyId: localBabyId,
            startedAtUtc: startedAt,
            enteredTimeZoneId: belgradeId,
            enteredUtcOffsetSeconds: 3600,
            tags: tags,
            createdAtUtc: startedAt,
            bootSessionId: "local-boot",
            startedMonotonicSeconds: monotonic
        )
    }

    private func makeSleepPayload(startedAt: Date, tags: [SleepTag], origin: String) -> ZajednoSleepDraftPayload {
        ZajednoSleepDraftPayload(
            draftId: UUID(),
            sharedBabyId: sharedBabyId,
            isActive: true,
            startedAtUtc: startedAt,
            enteredTimeZoneId: belgradeId,
            enteredUtcOffsetSeconds: 3600,
            tags: tags,
            createdAtUtc: startedAt,
            updatedAtUtc: startedAt,
            revision: 1,
            originDeviceId: origin
        )
    }

    private func makeInactiveFeedClearPayload(updatedAt: Date) -> ZajednoFeedDraftPayload {
        ZajednoFeedDraftPayload(
            draftId: UUID(),
            sharedBabyId: sharedBabyId,
            isActive: false,
            startedAtUtc: nil,
            enteredTimeZoneId: nil,
            enteredUtcOffsetSeconds: nil,
            activeSide: nil,
            isPaused: false,
            lastResumedAtUtc: nil,
            leftAccumulatedSeconds: 0,
            rightAccumulatedSeconds: 0,
            createdAtUtc: nil,
            updatedAtUtc: updatedAt,
            revision: 2,
            originDeviceId: "dev-b"
        )
    }
}
