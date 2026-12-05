import Foundation
import RhythmDomain

/// Persistence coordinator bridging `SQLiteEventStore` (`outbox_ops` + `sync_metadata`) to `ZajednoSyncing`.
/// Platform-neutral and 100% Linux-testable; CloudKit transport sits strictly outside `LittleRhythmCore`.
public actor ZajednoSyncStore {
    let store: SQLiteEventStore

    public init(store: SQLiteEventStore) {
        self.store = store
    }

    public func isEnabled() async throws -> Bool {
        try await store.loadSyncMetadataValue(forKey: ZajednoMetadataKey.enabled) == "1"
    }

    public func loadConfig() async throws -> ZajednoSyncConfig? {
        try await loadJSON(ZajednoSyncConfig.self, forKey: ZajednoMetadataKey.config)
    }

    public func ensureInstallDeviceId() async throws -> String {
        try await store.ensureInstallDeviceId()
    }

    public func enableAsOwner(
        zoneName: String,
        ownerName: String,
        now: Date = Date()
    ) async throws -> ZajednoSyncConfig {
        if let existing = try await loadConfig(),
            try await isEnabled(),
            existing.role == .owner
        {
            await store.setOutboxRecordingEnabled(true)
            return existing
        }

        let deviceId = try await store.ensureInstallDeviceId()
        let activeBaby = try await store.fetchActiveBaby()
        let config = ZajednoSyncConfig(
            role: .owner,
            zoneName: zoneName,
            ownerName: ownerName,
            localBabyId: activeBaby.id,
            sharedBabyId: UUID()
        )
        try await saveJSON(config, forKey: ZajednoMetadataKey.config, at: now)
        try await store.saveSyncMetadataValue("1", forKey: ZajednoMetadataKey.enabled, at: now)
        await store.setOutboxRecordingEnabled(true)
        try await registerLocalParticipantOnEnable(deviceId: deviceId, at: now)
        let seedCount = try await store.seedInitialZajednoOutbox(localBabyId: activeBaby.id, at: now)
        CoreDiagnosticsLog.syncEnabled(isOwner: true, seedCount: seedCount)
        return config
    }

    public func acceptShare(
        zoneName: String,
        ownerName: String,
        sharedBabyId: UUID,
        now: Date = Date()
    ) async throws -> ZajednoSyncConfig {
        let deviceId = try await store.ensureInstallDeviceId()
        _ = try await store.preparePartnerSharedBaby(sharedBabyId: sharedBabyId, now: now)
        let config = ZajednoSyncConfig(
            role: .participant,
            zoneName: zoneName,
            ownerName: ownerName,
            localBabyId: sharedBabyId,
            sharedBabyId: sharedBabyId
        )
        try await saveJSON(config, forKey: ZajednoMetadataKey.config, at: now)
        try await store.saveSyncMetadataValue("1", forKey: ZajednoMetadataKey.enabled, at: now)
        await store.setOutboxRecordingEnabled(true)
        try await registerLocalParticipantOnEnable(deviceId: deviceId, at: now)
        CoreDiagnosticsLog.syncEnabled(isOwner: false, seedCount: 0)
        return config
    }

    /// D14: stops sharing immediately while keeping a full local copy of every baby, event, draft, and care record.
    public func stopSharing(now: Date = Date()) async throws {
        await store.setOutboxRecordingEnabled(false)
        try await store.clearOutboxOps()
        try await store.deleteSyncMetadataValues(withPrefix: ZajednoMetadataKey.prefix)
        CoreDiagnosticsLog.syncStopped()
        _ = now
    }

    public func peekPendingRecordNames(limit: Int = 64) async throws -> [String] {
        guard try await isEnabled(), let config = try await loadConfig() else {
            return []
        }
        let scanLimit = max(limit * 10, 500)
        let ops = try await store.fetchRetryableOutboxOps(maxAttempts: 8, limit: scanLimit)
        let localDeviceId = try await store.loadPreferences().installDeviceId
        var ordered: [String] = []
        var seen = Set<String>()
        for operation in ops {
            guard
                let record = ZajednoAllowListMapper.mapOutboxOp(
                    operation,
                    sharedBabyId: config.sharedBabyId,
                    localBabyId: config.localBabyId,
                    localDeviceId: localDeviceId
                )
            else {
                continue
            }
            if seen.insert(record.recordName).inserted {
                ordered.append(record.recordName)
                if ordered.count >= limit {
                    break
                }
            }
        }
        return ordered
    }

    public func preparePendingWireBatches(
        limit: Int = 40,
        allowedRecordNames: Set<String>? = nil,
        now: Date = Date()
    ) async throws -> [ZajednoPreparedOutboxBatch] {
        guard try await isEnabled(), let config = try await loadConfig() else {
            return []
        }
        let scanLimit = max(limit * 10, 500)
        let ops = try await store.fetchRetryableOutboxOps(maxAttempts: 8, limit: scanLimit)
        guard !ops.isEmpty else { return [] }

        let localDeviceId = try await store.loadPreferences().installDeviceId
        let collected = collectWireBatches(
            ops: ops,
            config: config,
            localDeviceId: localDeviceId,
            allowedRecordNames: allowedRecordNames,
            maxRecords: max(1, limit)
        )
        if !collected.ignoredOpIds.isEmpty {
            try await store.acknowledgeOutboxOps(opIds: collected.ignoredOpIds, at: now)
        }
        if !collected.inFlightOpIds.isEmpty {
            try await store.markOutboxOpsInFlight(opIds: collected.inFlightOpIds, at: now)
        }
        CoreDiagnosticsLog.syncBatchPrepared(
            wireCount: collected.batches.count,
            filteredCount: collected.ignoredOpIds.count
        )
        return collected.batches
    }

    public func acknowledgeBatch(opIds: [UUID], at now: Date = Date()) async throws {
        try await store.acknowledgeOutboxOps(opIds: opIds, at: now)
    }

    public func failBatch(opIds: [UUID], at now: Date = Date()) async throws {
        try await store.failOutboxOps(opIds: opIds, at: now)
    }

    public func requeueBatch(opIds: [UUID], at now: Date = Date()) async throws {
        try await store.requeueOutboxOps(opIds: opIds, at: now)
    }

    public func requeueInFlight(at now: Date = Date()) async throws {
        try await store.requeueInFlightOutboxOps(at: now)
    }

    public func currentStateSnapshot(
        accountUnavailableReason: ZajednoUnavailableReason? = nil,
        cloudKitParticipantCount: Int? = nil
    ) async throws -> ZajednoState {
        guard try await isEnabled(), let config = try await loadConfig() else {
            return .off
        }
        if let accountUnavailableReason {
            return .unavailable(accountUnavailableReason)
        }
        let localDeviceId = try await store.loadPreferences().installDeviceId
        let storedParticipants = try await loadParticipants()
        let participants = storedParticipants.map { stored in
            ZajednoParticipant(
                id: stored.id,
                displayName: stored.displayName,
                isCurrentDevice: stored.id == localDeviceId
            )
        }
        let hasPartner =
            config.role == .participant
            || participants.contains { !$0.isCurrentDevice }
            || (cloudKitParticipantCount ?? 0) >= 2
        guard hasPartner else {
            return .waitingForPartner
        }
        let summary = ZajednoShareSummary(
            participants: participants,
            isOwner: config.role == .owner,
            lastSyncedAtUtc: try await loadLastSyncedDate()
        )
        return .sharing(summary)
    }

    private struct CollectedWireBatches {
        let batches: [ZajednoPreparedOutboxBatch]
        let inFlightOpIds: [UUID]
        let ignoredOpIds: [UUID]
    }

    private func collectWireBatches(
        ops: [OutboxOp],
        config: ZajednoSyncConfig,
        localDeviceId: String?,
        allowedRecordNames: Set<String>?,
        maxRecords: Int
    ) -> CollectedWireBatches {
        var orderedNames: [String] = []
        var latestByName: [String: ZajednoWireRecord] = [:]
        var opIdsByName: [String: [UUID]] = [:]
        var ignoredOpIds: [UUID] = []

        for operation in ops {
            if let record = ZajednoAllowListMapper.mapOutboxOp(
                operation,
                sharedBabyId: config.sharedBabyId,
                localBabyId: config.localBabyId,
                localDeviceId: localDeviceId
            ) {
                if let allowedRecordNames, !allowedRecordNames.contains(record.recordName) {
                    continue
                }
                if latestByName[record.recordName] == nil {
                    guard orderedNames.count < maxRecords else { continue }
                    orderedNames.append(record.recordName)
                }
                latestByName[record.recordName] = record
                opIdsByName[record.recordName, default: []].append(operation.opId)
            } else {
                ignoredOpIds.append(operation.opId)
            }
        }

        var batches: [ZajednoPreparedOutboxBatch] = []
        var inFlightOpIds: [UUID] = []
        for name in orderedNames {
            if let record = latestByName[name], let opIds = opIdsByName[name] {
                batches.append(ZajednoPreparedOutboxBatch(record: record, opIds: opIds))
                inFlightOpIds.append(contentsOf: opIds)
            }
        }
        return CollectedWireBatches(
            batches: batches,
            inFlightOpIds: inFlightOpIds,
            ignoredOpIds: ignoredOpIds
        )
    }
}
