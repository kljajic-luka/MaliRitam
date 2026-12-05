import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Zajedno Merge Policy — LWW, Tombstones, Babies & Hugs")
struct ZajednoMergePolicyTests {
    @Test("LWW breaks ties on updatedAtUtc -> revision -> originDeviceId")
    func lwwTieBreakingRules() {
        let base = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 3)
        let older = ZajednoVersionStamp(updatedAtUtc: base, revision: 9, originDeviceId: "zzz")
        let newer = ZajednoVersionStamp(updatedAtUtc: base.addingTimeInterval(1), revision: 1, originDeviceId: "aaa")
        #expect(ZajednoMergePolicy.incomingWins(incoming: newer, local: older))
        #expect(!ZajednoMergePolicy.incomingWins(incoming: older, local: newer))

        let revOne = ZajednoVersionStamp(updatedAtUtc: base, revision: 1, originDeviceId: "zzz")
        let revTwo = ZajednoVersionStamp(updatedAtUtc: base, revision: 2, originDeviceId: "aaa")
        #expect(ZajednoMergePolicy.incomingWins(incoming: revTwo, local: revOne))
        #expect(!ZajednoMergePolicy.incomingWins(incoming: revOne, local: revTwo))

        let devA = ZajednoVersionStamp(updatedAtUtc: base, revision: 2, originDeviceId: "dev-a")
        let devB = ZajednoVersionStamp(updatedAtUtc: base, revision: 2, originDeviceId: "dev-b")
        #expect(ZajednoMergePolicy.incomingWins(incoming: devB, local: devA))
        #expect(!ZajednoMergePolicy.incomingWins(incoming: devA, local: devB))
        #expect(!ZajednoMergePolicy.incomingWins(incoming: devA, local: devA))
    }

    @Test("Remote tombstone soft-deletes without hard delete and stale active edit cannot resurrect it")
    func remoteTombstoneWinsAndStaleEditCannotResurrect() {
        let start = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 1)
        let localBabyId = BabyProfile.defaultBabyId
        let sharedBabyId = UUID()
        let eventId = UUID()

        let localActive = makeDiaperEvent(id: eventId, babyId: localBabyId, at: start, origin: "dev-a")
        let tombstonePayload = makeDiaperPayload(
            id: eventId,
            sharedBabyId: sharedBabyId,
            occurredAt: start,
            updatedAt: start.addingTimeInterval(60),
            deletedAt: start.addingTimeInterval(60)
        )
        let deleteMerge = ZajednoMergePolicy.mergeEvent(
            local: localActive,
            incoming: tombstonePayload,
            localBabyId: localBabyId,
            localDeviceId: "dev-a"
        )
        #expect(deleteMerge.appliedEvent?.deletedAtUtc == start.addingTimeInterval(60))
        #expect(deleteMerge.appliedEvent?.revision == 2)
        #expect(deleteMerge.remoteChange == .historyChanged)

        let staleEdit = makeDiaperPayload(
            id: eventId,
            sharedBabyId: sharedBabyId,
            occurredAt: start,
            updatedAt: start.addingTimeInterval(30),
            deletedAt: nil
        )
        let staleMerge = ZajednoMergePolicy.mergeEvent(
            local: deleteMerge.appliedEvent,
            incoming: staleEdit,
            localBabyId: localBabyId,
            localDeviceId: "dev-a"
        )
        #expect(staleMerge.appliedEvent == nil)
    }

    private func makeDiaperEvent(id: UUID, babyId: UUID, at start: Date, origin: String) -> BabyEvent {
        BabyEvent(
            id: id,
            babyId: babyId,
            occurredAtUtc: start,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            payload: .diaper(DiaperDetails(diaperType: .wet, note: "Local note")),
            createdAtUtc: start,
            updatedAtUtc: start,
            deletedAtUtc: nil,
            revision: 1,
            originDeviceId: origin
        )
    }

    private func makeDiaperPayload(
        id: UUID,
        sharedBabyId: UUID,
        occurredAt: Date,
        updatedAt: Date,
        deletedAt: Date?
    ) -> ZajednoEventPayload {
        ZajednoEventPayload(
            id: id,
            sharedBabyId: sharedBabyId,
            occurredAtUtc: occurredAt,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            payload: .diaper(DiaperDetails(diaperType: .wet, note: "Local note")),
            createdAtUtc: occurredAt,
            updatedAtUtc: updatedAt,
            deletedAtUtc: deletedAt,
            revision: 2,
            originDeviceId: "dev-b"
        )
    }

    @Test("Baby merge preserves local feedingMode, volumeUnit, and manualStage")
    func babyMergePreservesLocalSettings() {
        let created = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 10, day: 1, hour: 8)
        let updated = created.addingTimeInterval(600)
        let localBabyId = BabyProfile.defaultBabyId
        let local = BabyProfile(
            id: localBabyId,
            nickname: nil,
            birthDateIso: nil,
            manualStage: .steadyRhythm,
            feedingMode: .formula,
            volumeUnit: .oz,
            createdAtUtc: created,
            updatedAtUtc: created
        )
        let incoming = ZajednoBabyPayload(
            sharedBabyId: UUID(),
            nickname: "Mila",
            birthDateIso: "2026-09-15",
            createdAtUtc: created,
            updatedAtUtc: updated,
            originDeviceId: "dev-b"
        )
        let decision = ZajednoMergePolicy.mergeBaby(local: local, incoming: incoming, localBabyId: localBabyId)
        guard case .apply(let merged, let changed) = decision else {
            Issue.record("Expected .apply")
            return
        }
        #expect(changed)
        #expect(merged.nickname == "Mila")
        #expect(merged.birthDateIso == "2026-09-15")
        #expect(merged.manualStage == .steadyRhythm)
        #expect(merged.feedingMode == .formula)
        #expect(merged.volumeUnit == .oz)
    }

    @Test("Hugs deduplicate by UUID, ignore own echo for alert, and preserve remote unseen")
    func hugsDeduplicateAndFilterOwnEcho() {
        let sentAt = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 2)
        let ownEcho = ZajednoHugPayload(id: UUID(), fromParticipantId: "dev-a", sentAtUtc: sentAt)
        let echoMerge = ZajednoMergePolicy.mergeHug(existing: [], incoming: ownEcho, localDeviceId: "dev-a")
        #expect(echoMerge.didChange)
        #expect(echoMerge.emittedChange == nil)
        #expect(echoMerge.hugs.first?.seenAtUtc == sentAt)

        let remoteHug = ZajednoHugPayload(
            id: UUID(),
            fromParticipantId: "dev-b",
            sentAtUtc: sentAt.addingTimeInterval(30)
        )
        let remoteMerge = ZajednoMergePolicy.mergeHug(
            existing: echoMerge.hugs,
            incoming: remoteHug,
            localDeviceId: "dev-a"
        )
        #expect(remoteMerge.didChange)
        #expect(remoteMerge.hugs.count == 2)
        #expect(remoteMerge.hugs.first?.seenAtUtc == nil)
        if case .hugReceived(let received) = remoteMerge.emittedChange {
            #expect(received.id == remoteHug.id)
        } else {
            Issue.record("Expected .hugReceived")
        }

        let duplicateMerge = ZajednoMergePolicy.mergeHug(
            existing: remoteMerge.hugs,
            incoming: remoteHug,
            localDeviceId: "dev-a"
        )
        #expect(!duplicateMerge.didChange)
        #expect(duplicateMerge.emittedChange == nil)
    }
}
