import Foundation
import RhythmDomain

public enum ZajednoMetadataKey {
    public static let prefix = "zajedno."
    public static let enabled = "zajedno.enabled"
    public static let config = "zajedno.config"
    public static let engineState = "zajedno.engine_state"
    public static let shareFields = "zajedno.share_fields"
    public static let participants = "zajedno.participants"
    public static let hugs = "zajedno.hugs"
    public static let lastSyncedAtUtc = "zajedno.last_synced_utc"
    public static let sleepDraftMeta = "zajedno.meta.sleep_draft"
    public static let feedDraftMeta = "zajedno.meta.feed_draft"
}

public enum ZajednoSyncRole: String, Codable, Equatable, Sendable {
    case owner
    case participant
}

public struct ZajednoSyncConfig: Codable, Equatable, Sendable {
    public let role: ZajednoSyncRole
    public let zoneName: String
    public let ownerName: String
    public let localBabyId: UUID
    public let sharedBabyId: UUID

    public init(
        role: ZajednoSyncRole,
        zoneName: String,
        ownerName: String,
        localBabyId: UUID,
        sharedBabyId: UUID
    ) {
        self.role = role
        self.zoneName = zoneName
        self.ownerName = ownerName
        self.localBabyId = localBabyId
        self.sharedBabyId = sharedBabyId
    }
}

public struct ZajednoPreparedOutboxBatch: Equatable, Sendable {
    public let record: ZajednoWireRecord
    public let opIds: [UUID]

    public init(record: ZajednoWireRecord, opIds: [UUID]) {
        self.record = record
        self.opIds = opIds
    }
}

public struct ZajednoRemoteApplyOutcome: Equatable, Sendable {
    public let didMutateLocalData: Bool
    public let changes: [ZajednoRemoteChange]
    public let reuploadRecords: [ZajednoWireRecord]

    public init(
        didMutateLocalData: Bool,
        changes: [ZajednoRemoteChange],
        reuploadRecords: [ZajednoWireRecord]
    ) {
        self.didMutateLocalData = didMutateLocalData
        self.changes = changes
        self.reuploadRecords = reuploadRecords
    }

    public static let empty = ZajednoRemoteApplyOutcome(
        didMutateLocalData: false,
        changes: [],
        reuploadRecords: []
    )
}

struct ZajednoStoredHug: Codable, Equatable, Sendable {
    let id: UUID
    let fromParticipantId: String
    let sentAtUtc: Date
    let seenAtUtc: Date?

    init(hug: ZajednoHug) {
        self.id = hug.id
        self.fromParticipantId = hug.fromParticipantId
        self.sentAtUtc = hug.sentAtUtc
        self.seenAtUtc = hug.seenAtUtc
    }

    var hug: ZajednoHug {
        ZajednoHug(
            id: id,
            fromParticipantId: fromParticipantId,
            sentAtUtc: sentAtUtc,
            seenAtUtc: seenAtUtc
        )
    }
}
