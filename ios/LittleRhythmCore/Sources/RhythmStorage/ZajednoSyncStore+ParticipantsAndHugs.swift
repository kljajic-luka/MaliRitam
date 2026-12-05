import Foundation
import RhythmDomain

extension ZajednoSyncStore {
    public func loadEngineStateData() async throws -> Data? {
        guard let encoded = try await store.loadSyncMetadataValue(forKey: ZajednoMetadataKey.engineState) else {
            return nil
        }
        return Data(base64Encoded: encoded)
    }

    public func saveEngineStateData(_ data: Data?, at now: Date = Date()) async throws {
        if let data {
            try await store.saveSyncMetadataValue(
                data.base64EncodedString(),
                forKey: ZajednoMetadataKey.engineState,
                at: now
            )
        } else {
            try await store.deleteSyncMetadataValue(forKey: ZajednoMetadataKey.engineState)
        }
    }

    public func loadShareSystemFieldsData() async throws -> Data? {
        guard let encoded = try await store.loadSyncMetadataValue(forKey: ZajednoMetadataKey.shareFields) else {
            return nil
        }
        return Data(base64Encoded: encoded)
    }

    public func saveShareSystemFieldsData(_ data: Data?, at now: Date = Date()) async throws {
        if let data {
            try await store.saveSyncMetadataValue(
                data.base64EncodedString(),
                forKey: ZajednoMetadataKey.shareFields,
                at: now
            )
        } else {
            try await store.deleteSyncMetadataValue(forKey: ZajednoMetadataKey.shareFields)
        }
    }

    public func recordLastSynced(at now: Date) async throws {
        try await store.saveSyncMetadataValue(
            String(now.timeIntervalSince1970),
            forKey: ZajednoMetadataKey.lastSyncedAtUtc,
            at: now
        )
    }

    public func setLocalDisplayName(_ rawName: String, at now: Date = Date()) async throws {
        let deviceId = try await store.ensureInstallDeviceId()
        let clean = ZajednoAllowListMapper.sanitizeDisplayName(rawName)
        let payload = ZajednoParticipantNamePayload(
            participantId: deviceId,
            displayName: clean,
            updatedAtUtc: now
        )
        let current = try await loadParticipants()
        let merged = ZajednoMergePolicy.mergeParticipant(existing: current, incoming: payload)
        try await saveJSON(merged, forKey: ZajednoMetadataKey.participants, at: now)
        if try await isEnabled() {
            try await store.enqueueCustomOutboxMutation(
                SQLiteEventStore.OutboxMutation(
                    entityType: ZajednoEntityKind.participantName.rawValue,
                    entityId: UUID(uuidString: deviceId) ?? UUID(),
                    baseRevision: 1,
                    opKind: .upsert,
                    payload: payload,
                    timestamp: now
                )
            )
        }
    }

    public func createAndEnqueueHug(at now: Date = Date()) async throws -> ZajednoHug {
        let deviceId = try await store.ensureInstallDeviceId()
        let payload = ZajednoHugPayload(id: UUID(), fromParticipantId: deviceId, sentAtUtc: now)
        let existing = try await loadHugs()
        let mergeResult = ZajednoMergePolicy.mergeHug(
            existing: existing,
            incoming: payload,
            localDeviceId: deviceId
        )
        if mergeResult.didChange {
            try await saveHugs(mergeResult.hugs, at: now)
        }
        if try await isEnabled() {
            try await store.enqueueCustomOutboxMutation(
                SQLiteEventStore.OutboxMutation(
                    entityType: ZajednoEntityKind.hug.rawValue,
                    entityId: payload.id,
                    baseRevision: 1,
                    opKind: .upsert,
                    payload: payload,
                    timestamp: now
                )
            )
        }
        return payload.toHug(seenAtUtc: now)
    }

    public func unseenHugs() async throws -> [ZajednoHug] {
        guard try await isEnabled() else { return [] }
        let hugs = try await loadHugs()
        return hugs.filter { $0.seenAtUtc == nil }
    }

    public func markHugsSeen(through: Date, at now: Date = Date()) async throws {
        var hugs = try await loadHugs()
        var changed = false
        for idx in hugs.indices where hugs[idx].seenAtUtc == nil && hugs[idx].sentAtUtc <= through {
            let original = hugs[idx]
            hugs[idx] = ZajednoHug(
                id: original.id,
                fromParticipantId: original.fromParticipantId,
                sentAtUtc: original.sentAtUtc,
                seenAtUtc: now
            )
            changed = true
        }
        if changed {
            try await saveHugs(hugs, at: now)
        }
    }

    func registerLocalParticipantOnEnable(deviceId: String, at now: Date) async throws {
        let existing = try await loadParticipants()
        if let local = existing.first(where: { $0.id == deviceId }) {
            let payload = ZajednoParticipantNamePayload(
                participantId: deviceId,
                displayName: local.displayName,
                updatedAtUtc: max(now, local.updatedAtUtc)
            )
            try await store.enqueueCustomOutboxMutation(
                SQLiteEventStore.OutboxMutation(
                    entityType: ZajednoEntityKind.participantName.rawValue,
                    entityId: UUID(uuidString: deviceId) ?? UUID(),
                    baseRevision: 1,
                    opKind: .upsert,
                    payload: payload,
                    timestamp: payload.updatedAtUtc
                )
            )
            return
        }
        let placeholder = ZajednoParticipantNamePayload(
            participantId: deviceId,
            displayName: "",
            updatedAtUtc: now
        )
        let merged = ZajednoMergePolicy.mergeParticipant(existing: existing, incoming: placeholder)
        try await saveJSON(merged, forKey: ZajednoMetadataKey.participants, at: now)
    }

    func loadParticipants() async throws -> [ZajednoStoredParticipant] {
        try await loadJSON([ZajednoStoredParticipant].self, forKey: ZajednoMetadataKey.participants) ?? []
    }

    func loadHugs() async throws -> [ZajednoHug] {
        let stored = try await loadJSON([ZajednoStoredHug].self, forKey: ZajednoMetadataKey.hugs) ?? []
        return stored.map(\.hug)
    }

    func saveHugs(_ hugs: [ZajednoHug], at now: Date) async throws {
        try await saveJSON(hugs.map(ZajednoStoredHug.init(hug:)), forKey: ZajednoMetadataKey.hugs, at: now)
    }

    func loadLastSyncedDate() async throws -> Date? {
        guard let raw = try await store.loadSyncMetadataValue(forKey: ZajednoMetadataKey.lastSyncedAtUtc),
            let epoch = Double(raw)
        else {
            return nil
        }
        return Date(timeIntervalSince1970: epoch)
    }

    func loadJSON<Value: Decodable>(_ type: Value.Type, forKey key: String) async throws -> Value? {
        guard let raw = try await store.loadSyncMetadataValue(forKey: key),
            let data = raw.data(using: .utf8)
        else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        return try decoder.decode(type, from: data)
    }

    func saveJSON<Value: Encodable>(_ value: Value, forKey key: String, at now: Date) async throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(value)
        guard let json = String(bytes: data, encoding: .utf8) else {
            throw StorageError.queryFailed("Failed to encode \(key) JSON")
        }
        try await store.saveSyncMetadataValue(json, forKey: key, at: now)
    }
}
