import Foundation

/// Pure allow-list filter and mapper translating local `OutboxOp` rows into outbound `ZajednoWireRecord`s.
/// Any non-allow-listed `entity_type` (including `care_entry` and `care_item` for `Dnevna nega`) returns `nil`.
public enum ZajednoAllowListMapper {
    public static let maxDisplayNameLength = 60

    public static func isAllowListed(entityType: String) -> Bool {
        ZajednoEntityKind.allowListed(entityType: entityType) != nil
    }

    public static func sanitizeDisplayName(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(maxDisplayNameLength))
    }

    public static func mapOutboxOp(
        _ operation: OutboxOp,
        sharedBabyId: UUID,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoWireRecord? {
        guard let kind = ZajednoEntityKind.allowListed(entityType: operation.entityType),
            let data = operation.payloadJson.data(using: .utf8)
        else {
            return nil
        }

        let decoder = makeOutboxDecoder()
        switch kind {
        case .baby:
            return mapBabyOp(
                data: data,
                decoder: decoder,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: localDeviceId
            )
        case .event:
            return mapEventOp(
                data: data,
                decoder: decoder,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId
            )
        case .activeSleepDraft:
            return mapSleepDraftOp(
                data: data,
                decoder: decoder,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: localDeviceId
            )
        case .activeFeedDraft:
            return mapFeedDraftOp(
                data: data,
                decoder: decoder,
                sharedBabyId: sharedBabyId,
                localBabyId: localBabyId,
                localDeviceId: localDeviceId
            )
        case .hug:
            return mapHugOp(data: data, decoder: decoder)
        case .participantName:
            return mapParticipantOp(data: data, decoder: decoder)
        }
    }

    private static func mapBabyOp(
        data: Data,
        decoder: JSONDecoder,
        sharedBabyId: UUID,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoWireRecord? {
        guard let baby = try? decoder.decode(BabyProfile.self, from: data),
            baby.id == localBabyId,
            baby.archivedAtUtc == nil
        else {
            return nil
        }
        let payload = ZajednoBabyPayload(
            baby: baby,
            sharedBabyId: sharedBabyId,
            originDeviceId: localDeviceId
        )
        return ZajednoWireRecord(
            recordName: ZajednoWireRecord.babyRecordName(sharedBabyId: sharedBabyId),
            content: .baby(payload)
        )
    }

    private static func mapEventOp(
        data: Data,
        decoder: JSONDecoder,
        sharedBabyId: UUID,
        localBabyId: UUID
    ) -> ZajednoWireRecord? {
        guard let event = try? decoder.decode(BabyEvent.self, from: data),
            event.babyId == localBabyId
        else {
            return nil
        }
        let payload = ZajednoEventPayload(event: event, sharedBabyId: sharedBabyId)
        return ZajednoWireRecord(
            recordName: ZajednoWireRecord.eventRecordName(eventId: event.id),
            content: .event(payload)
        )
    }

    private static func mapSleepDraftOp(
        data: Data,
        decoder: JSONDecoder,
        sharedBabyId: UUID,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoWireRecord? {
        guard let envelope = try? decoder.decode(ZajednoDraftOutboxEnvelope<ActiveSleepDraft>.self, from: data),
            envelope.babyId == localBabyId
        else {
            return nil
        }
        let draft = envelope.isActive ? envelope.draft : nil
        let payload = ZajednoSleepDraftPayload(
            draftId: envelope.draftId,
            sharedBabyId: sharedBabyId,
            isActive: envelope.isActive && draft != nil,
            startedAtUtc: draft?.startedAtUtc,
            enteredTimeZoneId: draft?.enteredTimeZoneId,
            enteredUtcOffsetSeconds: draft?.enteredUtcOffsetSeconds,
            tags: draft?.tags ?? [],
            createdAtUtc: draft?.createdAtUtc,
            updatedAtUtc: envelope.updatedAtUtc,
            revision: envelope.revision,
            originDeviceId: envelope.originDeviceId ?? localDeviceId
        )
        return ZajednoWireRecord(
            recordName: ZajednoWireRecord.sleepDraftRecordName(sharedBabyId: sharedBabyId),
            content: .activeSleepDraft(payload)
        )
    }

    private static func mapFeedDraftOp(
        data: Data,
        decoder: JSONDecoder,
        sharedBabyId: UUID,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoWireRecord? {
        guard let envelope = try? decoder.decode(ZajednoDraftOutboxEnvelope<ActiveFeedDraft>.self, from: data),
            envelope.babyId == localBabyId
        else {
            return nil
        }
        let draft = envelope.isActive ? envelope.draft : nil
        let payload = ZajednoFeedDraftPayload(
            draftId: envelope.draftId,
            sharedBabyId: sharedBabyId,
            isActive: envelope.isActive && draft != nil,
            startedAtUtc: draft?.startedAtUtc,
            enteredTimeZoneId: draft?.enteredTimeZoneId,
            enteredUtcOffsetSeconds: draft?.enteredUtcOffsetSeconds,
            activeSide: draft?.activeSide,
            isPaused: draft?.isPaused ?? false,
            lastResumedAtUtc: draft?.lastResumedAtUtc,
            leftAccumulatedSeconds: draft?.leftAccumulatedSeconds ?? 0,
            rightAccumulatedSeconds: draft?.rightAccumulatedSeconds ?? 0,
            createdAtUtc: draft?.createdAtUtc,
            updatedAtUtc: envelope.updatedAtUtc,
            revision: envelope.revision,
            originDeviceId: envelope.originDeviceId ?? localDeviceId
        )
        return ZajednoWireRecord(
            recordName: ZajednoWireRecord.feedDraftRecordName(sharedBabyId: sharedBabyId),
            content: .activeFeedDraft(payload)
        )
    }

    private static func mapHugOp(data: Data, decoder: JSONDecoder) -> ZajednoWireRecord? {
        guard let payload = try? decoder.decode(ZajednoHugPayload.self, from: data),
            !payload.fromParticipantId.isEmpty
        else {
            return nil
        }
        return ZajednoWireRecord(
            recordName: ZajednoWireRecord.hugRecordName(hugId: payload.id),
            content: .hug(payload)
        )
    }

    private static func mapParticipantOp(data: Data, decoder: JSONDecoder) -> ZajednoWireRecord? {
        guard let payload = try? decoder.decode(ZajednoParticipantNamePayload.self, from: data),
            !payload.participantId.isEmpty
        else {
            return nil
        }
        let clean = ZajednoParticipantNamePayload(
            participantId: payload.participantId,
            displayName: sanitizeDisplayName(payload.displayName),
            updatedAtUtc: payload.updatedAtUtc
        )
        return ZajednoWireRecord(
            recordName: ZajednoWireRecord.participantRecordName(participantId: clean.participantId),
            content: .participantName(clean)
        )
    }

    private static func makeOutboxDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .custom { nestedDecoder in
            let container = try nestedDecoder.singleValueContainer()
            if let numericEpoch = try? container.decode(Double.self) {
                return Date(timeIntervalSince1970: numericEpoch)
            }
            let text = try container.decode(String.self)
            let fractionalStrategy = Date.ISO8601FormatStyle.iso8601
                .year().month().day().time(includingFractionalSeconds: true)
            if let fractional = try? Date(text, strategy: fractionalStrategy) {
                return fractional
            }
            return try Date(text, strategy: .iso8601)
        }
        return decoder
    }
}
