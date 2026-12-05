import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Zajedno Allow-List & Wire Mapping")
struct ZajednoAllowListAndMappingTests {
    @Test("Allow-list excludes Dnevna nega care_entry and care_item completely")
    func allowListExcludesCareEntities() throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 3)
        let localBabyId = BabyProfile.defaultBabyId
        let sharedBabyId = UUID()
        let careItem = CareItem(
            babyId: localBabyId,
            name: "Vitamin D",
            category: .medication,
            actionVerb: .giving,
            pediatricianNote: "Private note",
            createdAtUtc: now,
            updatedAtUtc: now
        )
        let careEntry = CareEntry(
            babyId: localBabyId,
            itemId: careItem.id,
            itemNameSnapshot: careItem.name,
            categorySnapshot: .medication,
            actionVerb: .giving,
            recordedAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            note: "Private note",
            createdAtUtc: now,
            updatedAtUtc: now
        )

        let itemOp = try makeOp(entityType: "care_item", entityId: careItem.id, payload: careItem, at: now)
        let entryOp = try makeOp(entityType: "care_entry", entityId: careEntry.id, payload: careEntry, at: now)

        #expect(!ZajednoAllowListMapper.isAllowListed(entityType: "care_item"))
        #expect(!ZajednoAllowListMapper.isAllowListed(entityType: "care_entry"))
        #expect(!ZajednoAllowListMapper.isAllowListed(entityType: "medication"))
        #expect(
            ZajednoAllowListMapper.mapOutboxOp(
                itemOp,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: "dev-a"
            ) == nil
        )
        #expect(
            ZajednoAllowListMapper.mapOutboxOp(
                entryOp,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: "dev-a"
            ) == nil
        )
    }

    @Test("Baby mapping shares only nickname and birthDateIso while omitting local preferences")
    func babyMappingStripsLocalSettings() throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 9)
        let localBabyId = BabyProfile.defaultBabyId
        let sharedBabyId = UUID()
        let baby = BabyProfile(
            id: localBabyId,
            nickname: "Luka",
            birthDateIso: "2026-10-01",
            manualStage: .month1,
            feedingMode: .breastfeeding,
            volumeUnit: .oz,
            createdAtUtc: now,
            updatedAtUtc: now
        )
        let babyOp = try makeOp(entityType: "baby", entityId: localBabyId, payload: baby, at: now)

        let mapped = try #require(
            ZajednoAllowListMapper.mapOutboxOp(
                babyOp,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: "dev-a"
            )
        )
        guard case .baby(let payload) = mapped.content else {
            Issue.record("Expected .baby payload")
            return
        }
        #expect(payload.sharedBabyId == sharedBabyId)
        #expect(payload.nickname == "Luka")
        #expect(payload.birthDateIso == "2026-10-01")
        let wireData = try mapped.encodePayloadJSON()
        let wireJSON = try #require(String(bytes: wireData, encoding: .utf8))
        #expect(!wireJSON.contains("feedingMode"))
        #expect(!wireJSON.contains("volumeUnit"))
        #expect(!wireJSON.contains("manualStage"))
    }

    @Test("Events for another local baby never map into the shared zone")
    func isolatesEventsFromOtherLocalBaby() throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 4)
        let otherBabyId = UUID()
        let sharedBabyId = UUID()
        let otherEvent = BabyEvent(
            id: UUID(),
            babyId: otherBabyId,
            occurredAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            payload: .diaper(DiaperDetails(diaperType: .wet, note: "Private local baby")),
            createdAtUtc: now,
            updatedAtUtc: now,
            originDeviceId: "dev-b"
        )
        let otherOp = try makeOp(entityType: "event", entityId: otherEvent.id, payload: otherEvent, at: now)

        #expect(
            ZajednoAllowListMapper.mapOutboxOp(
                otherOp,
                sharedBabyId: sharedBabyId,
                localBabyId: BabyProfile.defaultBabyId,
                localDeviceId: "dev-b"
            ) == nil
        )
    }

    @Test("Draft mapping strips local monotonic boot anchors and round-trips wire JSON")
    func draftMappingStripsMonotonicAnchorsAndRoundTripsWire() throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 12, day: 5, hour: 2)
        let localBabyId = BabyProfile.defaultBabyId
        let sharedBabyId = UUID()
        let sleepDraft = ActiveSleepDraft(
            id: UUID(),
            babyId: localBabyId,
            startedAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            tags: [.crib],
            createdAtUtc: now,
            bootSessionId: "secret-local-boot-uuid",
            startedMonotonicSeconds: 12345.6
        )
        let envelope = ZajednoDraftOutboxEnvelope(
            draftId: sleepDraft.id,
            babyId: localBabyId,
            draft: sleepDraft,
            isActive: true,
            updatedAtUtc: now,
            revision: 1,
            originDeviceId: "dev-a"
        )
        let draftOp = try makeOp(entityType: "active_sleep_draft", entityId: sleepDraft.id, payload: envelope, at: now)

        let record = try #require(
            ZajednoAllowListMapper.mapOutboxOp(
                draftOp,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: "dev-a"
            )
        )
        let wireData = try record.encodePayloadJSON()
        let wireString = try #require(String(bytes: wireData, encoding: .utf8))
        #expect(!wireString.contains("secret-local-boot-uuid"))
        #expect(!wireString.contains("12345.6"))

        let decoded = try ZajednoWireRecord.decodePayloadJSON(
            kind: .activeSleepDraft,
            recordName: record.recordName,
            data: wireData
        )
        #expect(decoded == record)
    }

    private func makeOp<T: Encodable>(
        entityType: String,
        entityId: UUID,
        payload: T,
        at now: Date
    ) throws -> OutboxOp {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(payload)
        let json = try #require(String(bytes: data, encoding: .utf8))
        return OutboxOp(
            entityType: entityType,
            entityId: entityId,
            baseRev: 1,
            opKind: .upsert,
            payloadJson: json,
            createdAtUtc: now,
            updatedAtUtc: now
        )
    }
}
