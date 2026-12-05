import Foundation

/// LWW comparison tuple: `updated_at_utc`, tie-break `revision`, then `origin_device_id` (`ADR-040`).
public struct ZajednoVersionStamp: Equatable, Sendable {
    public let updatedAtUtc: Date
    public let revision: Int
    public let originDeviceId: String?

    public init(updatedAtUtc: Date, revision: Int, originDeviceId: String?) {
        self.updatedAtUtc = updatedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
    }
}

/// Persisted lightweight draft metadata in `sync_metadata` (`ZERO DDL`) for LWW conflict and stop-clear checks.
public struct ZajednoDraftMeta: Codable, Equatable, Sendable {
    public let draftId: UUID
    public let isCleared: Bool
    public let updatedAtUtc: Date
    public let revision: Int
    public let originDeviceId: String?

    public init(
        draftId: UUID,
        isCleared: Bool,
        updatedAtUtc: Date,
        revision: Int,
        originDeviceId: String?
    ) {
        self.draftId = draftId
        self.isCleared = isCleared
        self.updatedAtUtc = updatedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
    }

    public var versionStamp: ZajednoVersionStamp {
        ZajednoVersionStamp(
            updatedAtUtc: updatedAtUtc,
            revision: revision,
            originDeviceId: originDeviceId
        )
    }
}

/// Persisted participant record mapped from CloudKit and local preferences.
public struct ZajednoStoredParticipant: Codable, Equatable, Hashable, Identifiable, Sendable {
    public let id: String
    public let displayName: String
    public let updatedAtUtc: Date

    public init(id: String, displayName: String, updatedAtUtc: Date) {
        self.id = id
        self.displayName = displayName
        self.updatedAtUtc = updatedAtUtc
    }
}

public enum ZajednoBabyMergeDecision: Equatable, Sendable {
    case keepLocal
    case apply(BabyProfile, changed: Bool)
}

public struct ZajednoEventMergeResult: Equatable, Sendable {
    public let appliedEvent: BabyEvent?
    public let isNewInsert: Bool
    public let remoteChange: ZajednoRemoteChange?

    public init(appliedEvent: BabyEvent?, isNewInsert: Bool, remoteChange: ZajednoRemoteChange?) {
        self.appliedEvent = appliedEvent
        self.isNewInsert = isNewInsert
        self.remoteChange = remoteChange
    }
}

public struct ZajednoHugMergeResult: Equatable, Sendable {
    public let hugs: [ZajednoHug]
    public let didChange: Bool
    public let emittedChange: ZajednoRemoteChange?

    public init(hugs: [ZajednoHug], didChange: Bool, emittedChange: ZajednoRemoteChange?) {
        self.hugs = hugs
        self.didChange = didChange
        self.emittedChange = emittedChange
    }
}

/// Pure, deterministic LWW and tombstone-safe merge policy for Zajedno (`ADR-040`).
public enum ZajednoMergePolicy {
    /// Returns `true` iff `incoming` strictly outranks `local` on `(updatedAtUtc, revision, originDeviceId)`.
    public static func incomingWins(
        incoming: ZajednoVersionStamp,
        local: ZajednoVersionStamp
    ) -> Bool {
        if incoming.updatedAtUtc != local.updatedAtUtc {
            return incoming.updatedAtUtc > local.updatedAtUtc
        }
        if incoming.revision != local.revision {
            return incoming.revision > local.revision
        }
        let incomingOrigin = incoming.originDeviceId ?? ""
        let localOrigin = local.originDeviceId ?? ""
        return incomingOrigin > localOrigin
    }

    /// Merges remote baby nickname & birth date while preserving all local-only preferences on existing babies.
    public static func mergeBaby(
        local: BabyProfile?,
        incoming: ZajednoBabyPayload,
        localBabyId: UUID
    ) -> ZajednoBabyMergeDecision {
        let sanitizedNickname = sanitizeOptionalText(incoming.nickname, maxLength: EventValidator.maxNicknameLength)
        let sanitizedBirthDate = sanitizeOptionalText(incoming.birthDateIso, maxLength: 10)
        guard let local else {
            let inserted = BabyProfile(
                id: localBabyId,
                nickname: sanitizedNickname,
                birthDateIso: sanitizedBirthDate,
                manualStage: nil,
                feedingMode: .combo,
                volumeUnit: .ml,
                createdAtUtc: incoming.createdAtUtc,
                updatedAtUtc: incoming.updatedAtUtc,
                archivedAtUtc: nil
            )
            return .apply(inserted, changed: true)
        }
        guard incoming.updatedAtUtc > local.updatedAtUtc else {
            return .keepLocal
        }
        var updated = local
        updated.nickname = sanitizedNickname
        updated.birthDateIso = sanitizedBirthDate
        updated.updatedAtUtc = incoming.updatedAtUtc
        return .apply(updated, changed: updated != local)
    }

    /// Merges a remote event using LWW and soft-delete tombstones; never hard-deletes local rows.
    public static func mergeEvent(
        local: BabyEvent?,
        incoming: ZajednoEventPayload,
        localBabyId: UUID,
        localDeviceId: String?
    ) -> ZajednoEventMergeResult {
        let candidate = sanitizedIncomingEvent(incoming.toBabyEvent(localBabyId: localBabyId))
        let isFromRemote = incoming.originDeviceId != localDeviceId

        guard let local else {
            let remoteChange: ZajednoRemoteChange?
            if !isFromRemote {
                remoteChange = nil
            } else if candidate.deletedAtUtc != nil {
                remoteChange = .historyChanged
            } else {
                remoteChange = remoteChangeForNewEvent(candidate)
            }
            return ZajednoEventMergeResult(appliedEvent: candidate, isNewInsert: true, remoteChange: remoteChange)
        }

        if candidate == local {
            return ZajednoEventMergeResult(appliedEvent: nil, isNewInsert: false, remoteChange: nil)
        }

        let incomingStamp = ZajednoVersionStamp(
            updatedAtUtc: candidate.updatedAtUtc,
            revision: candidate.revision,
            originDeviceId: candidate.originDeviceId
        )
        let localStamp = ZajednoVersionStamp(
            updatedAtUtc: local.updatedAtUtc,
            revision: local.revision,
            originDeviceId: local.originDeviceId
        )
        guard incomingWins(incoming: incomingStamp, local: localStamp) else {
            return ZajednoEventMergeResult(appliedEvent: nil, isNewInsert: false, remoteChange: nil)
        }
        return ZajednoEventMergeResult(
            appliedEvent: candidate,
            isNewInsert: false,
            remoteChange: isFromRemote ? .historyChanged : nil
        )
    }

    public static func mergeHug(
        existing: [ZajednoHug],
        incoming: ZajednoHugPayload,
        localDeviceId: String?,
        maxStored: Int = 100
    ) -> ZajednoHugMergeResult {
        guard !existing.contains(where: { $0.id == incoming.id }) else {
            return ZajednoHugMergeResult(hugs: existing, didChange: false, emittedChange: nil)
        }
        let isOwnEcho = incoming.fromParticipantId == localDeviceId
        let hug = incoming.toHug(seenAtUtc: isOwnEcho ? incoming.sentAtUtc : nil)
        var updated = existing
        updated.append(hug)
        updated.sort { lhs, rhs in
            if lhs.sentAtUtc != rhs.sentAtUtc {
                return lhs.sentAtUtc > rhs.sentAtUtc
            }
            return lhs.id.uuidString > rhs.id.uuidString
        }
        if updated.count > maxStored {
            updated = Array(updated.prefix(maxStored))
        }
        return ZajednoHugMergeResult(
            hugs: updated,
            didChange: true,
            emittedChange: isOwnEcho ? nil : .hugReceived(hug)
        )
    }

    public static func mergeParticipant(
        existing: [ZajednoStoredParticipant],
        incoming: ZajednoParticipantNamePayload
    ) -> [ZajednoStoredParticipant] {
        guard !incoming.participantId.isEmpty else {
            return existing
        }
        let cleanName = ZajednoAllowListMapper.sanitizeDisplayName(incoming.displayName)
        let candidate = ZajednoStoredParticipant(
            id: incoming.participantId,
            displayName: cleanName,
            updatedAtUtc: incoming.updatedAtUtc
        )
        var updated = existing
        if let index = updated.firstIndex(where: { $0.id == incoming.participantId }) {
            let current = updated[index]
            if candidate.updatedAtUtc >= current.updatedAtUtc {
                updated[index] = candidate
            }
        } else {
            updated.append(candidate)
        }
        updated.sort { $0.id < $1.id }
        return updated
    }

    private static func remoteChangeForNewEvent(_ event: BabyEvent) -> ZajednoRemoteChange {
        switch event.payload {
        case .sleep(let details):
            let durationSec = max(0, Int(details.endedAtUtc.timeIntervalSince(event.occurredAtUtc).rounded()))
            return .sleepEnded(
                endedAtUtc: details.endedAtUtc,
                durationSec: durationSec,
                byParticipantId: event.originDeviceId
            )
        case .feed(let details):
            return .feedEnded(
                endedAtUtc: details.endedAtUtc ?? event.occurredAtUtc,
                byParticipantId: event.originDeviceId
            )
        case .diaper:
            return .diaperLogged(
                occurredAtUtc: event.occurredAtUtc,
                byParticipantId: event.originDeviceId
            )
        case .tummyTime:
            return .historyChanged
        }
    }

    private static func sanitizedIncomingEvent(_ event: BabyEvent) -> BabyEvent {
        var copy = event
        switch event.payload {
        case .feed(var details):
            details.note = sanitizeOptionalText(details.note, maxLength: EventValidator.maxNoteLength)
            copy.payload = .feed(details)
        case .diaper(var details):
            details.note = sanitizeOptionalText(details.note, maxLength: EventValidator.maxNoteLength)
            copy.payload = .diaper(details)
        case .sleep(var details):
            details.note = sanitizeOptionalText(details.note, maxLength: EventValidator.maxNoteLength)
            copy.payload = .sleep(details)
        case .tummyTime(var details):
            details.note = sanitizeOptionalText(details.note, maxLength: EventValidator.maxNoteLength)
            copy.payload = .tummyTime(details)
        }
        return copy
    }

    private static func sanitizeOptionalText(_ raw: String?, maxLength: Int) -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maxLength))
    }
}
