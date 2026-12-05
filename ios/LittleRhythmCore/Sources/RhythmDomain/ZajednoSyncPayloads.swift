import Foundation

/// Strictly allow-listed entity kinds permitted to leave the device in Zajedno sync (`ADR-040`).
/// `care_entry` and `care_item` (`Dnevna nega`) are deliberately absent.
public enum ZajednoEntityKind: String, Codable, CaseIterable, Sendable {
    case baby
    case event
    case activeSleepDraft = "active_sleep_draft"
    case activeFeedDraft = "active_feed_draft"
    case hug
    case participantName = "participant_name"

    public static func allowListed(entityType: String) -> ZajednoEntityKind? {
        ZajednoEntityKind(rawValue: entityType)
    }

    public var cloudKitRecordType: String {
        switch self {
        case .baby:
            return "ZajednoBaby"
        case .event:
            return "ZajednoEvent"
        case .activeSleepDraft:
            return "ZajednoActiveSleepDraft"
        case .activeFeedDraft:
            return "ZajednoActiveFeedDraft"
        case .hug:
            return "ZajednoHug"
        case .participantName:
            return "ZajednoParticipantName"
        }
    }

    public static func from(cloudKitRecordType: String) -> ZajednoEntityKind? {
        switch cloudKitRecordType {
        case "ZajednoBaby":
            return .baby
        case "ZajednoEvent":
            return .event
        case "ZajednoActiveSleepDraft":
            return .activeSleepDraft
        case "ZajednoActiveFeedDraft":
            return .activeFeedDraft
        case "ZajednoHug":
            return .hug
        case "ZajednoParticipantName":
            return .participantName
        default:
            return nil
        }
    }
}

/// Shared baby profile payload (strictly nickname + birth date per D12; excludes local feeding/unit/stage settings).
public struct ZajednoBabyPayload: Equatable, Codable, Sendable {
    public let sharedBabyId: UUID
    public let nickname: String?
    public let birthDateIso: String?
    public let createdAtUtc: Date
    public let updatedAtUtc: Date
    public let originDeviceId: String?

    public init(
        sharedBabyId: UUID,
        nickname: String?,
        birthDateIso: String?,
        createdAtUtc: Date,
        updatedAtUtc: Date,
        originDeviceId: String? = nil
    ) {
        self.sharedBabyId = sharedBabyId
        self.nickname = nickname
        self.birthDateIso = birthDateIso
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.originDeviceId = originDeviceId
    }

    public init(baby: BabyProfile, sharedBabyId: UUID, originDeviceId: String?) {
        self.init(
            sharedBabyId: sharedBabyId,
            nickname: baby.nickname,
            birthDateIso: baby.birthDateIso,
            createdAtUtc: baby.createdAtUtc,
            updatedAtUtc: baby.updatedAtUtc,
            originDeviceId: originDeviceId
        )
    }
}

/// Shared baby event payload covering feed, sleep, diaper, and tummy time including optional entry note (D12/D13).
public struct ZajednoEventPayload: Equatable, Codable, Sendable {
    public let id: UUID
    public let sharedBabyId: UUID
    public let occurredAtUtc: Date
    public let enteredTimeZoneId: String
    public let enteredUtcOffsetSeconds: Int
    public let payload: EventPayload
    public let createdAtUtc: Date
    public let updatedAtUtc: Date
    public let deletedAtUtc: Date?
    public let revision: Int
    public let originDeviceId: String?

    public init(
        id: UUID,
        sharedBabyId: UUID,
        occurredAtUtc: Date,
        enteredTimeZoneId: String,
        enteredUtcOffsetSeconds: Int,
        payload: EventPayload,
        createdAtUtc: Date,
        updatedAtUtc: Date,
        deletedAtUtc: Date?,
        revision: Int,
        originDeviceId: String?
    ) {
        self.id = id
        self.sharedBabyId = sharedBabyId
        self.occurredAtUtc = occurredAtUtc
        self.enteredTimeZoneId = enteredTimeZoneId
        self.enteredUtcOffsetSeconds = enteredUtcOffsetSeconds
        self.payload = payload
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
        self.deletedAtUtc = deletedAtUtc
        self.revision = revision
        self.originDeviceId = originDeviceId
    }

    public init(event: BabyEvent, sharedBabyId: UUID) {
        self.init(
            id: event.id,
            sharedBabyId: sharedBabyId,
            occurredAtUtc: event.occurredAtUtc,
            enteredTimeZoneId: event.enteredTimeZoneId,
            enteredUtcOffsetSeconds: event.enteredUtcOffsetSeconds,
            payload: event.payload,
            createdAtUtc: event.createdAtUtc,
            updatedAtUtc: event.updatedAtUtc,
            deletedAtUtc: event.deletedAtUtc,
            revision: event.revision,
            originDeviceId: event.originDeviceId
        )
    }

    public func toBabyEvent(localBabyId: UUID) -> BabyEvent {
        BabyEvent(
            id: id,
            babyId: localBabyId,
            occurredAtUtc: occurredAtUtc,
            enteredTimeZoneId: enteredTimeZoneId,
            enteredUtcOffsetSeconds: enteredUtcOffsetSeconds,
            payload: payload,
            createdAtUtc: createdAtUtc,
            updatedAtUtc: updatedAtUtc,
            deletedAtUtc: deletedAtUtc,
            revision: revision,
            originDeviceId: originDeviceId,
            legacySourceId: nil
        )
    }
}

/// Fixed-content hug payload (D4/D19 — zero free-text messaging).
public struct ZajednoHugPayload: Equatable, Codable, Sendable {
    public let id: UUID
    public let fromParticipantId: String
    public let sentAtUtc: Date

    public init(id: UUID, fromParticipantId: String, sentAtUtc: Date) {
        self.id = id
        self.fromParticipantId = fromParticipantId
        self.sentAtUtc = sentAtUtc
    }

    public func toHug(seenAtUtc: Date?) -> ZajednoHug {
        ZajednoHug(
            id: id,
            fromParticipantId: fromParticipantId,
            sentAtUtc: sentAtUtc,
            seenAtUtc: seenAtUtc
        )
    }
}

/// Self-authored participant display name payload (D9).
public struct ZajednoParticipantNamePayload: Equatable, Codable, Sendable {
    public let participantId: String
    public let displayName: String
    public let updatedAtUtc: Date

    public init(participantId: String, displayName: String, updatedAtUtc: Date) {
        self.participantId = participantId
        self.displayName = displayName
        self.updatedAtUtc = updatedAtUtc
    }
}
