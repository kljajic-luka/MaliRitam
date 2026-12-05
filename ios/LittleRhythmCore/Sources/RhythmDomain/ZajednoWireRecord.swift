import Foundation

/// Typed union of allow-listed Zajedno wire payloads.
public enum ZajednoRecordContent: Equatable, Codable, Sendable {
    case baby(ZajednoBabyPayload)
    case event(ZajednoEventPayload)
    case activeSleepDraft(ZajednoSleepDraftPayload)
    case activeFeedDraft(ZajednoFeedDraftPayload)
    case hug(ZajednoHugPayload)
    case participantName(ZajednoParticipantNamePayload)

    public var kind: ZajednoEntityKind {
        switch self {
        case .baby:
            return .baby
        case .event:
            return .event
        case .activeSleepDraft:
            return .activeSleepDraft
        case .activeFeedDraft:
            return .activeFeedDraft
        case .hug:
            return .hug
        case .participantName:
            return .participantName
        }
    }

    public var updatedAtUtc: Date {
        switch self {
        case .baby(let payload):
            return payload.updatedAtUtc
        case .event(let payload):
            return payload.updatedAtUtc
        case .activeSleepDraft(let payload):
            return payload.updatedAtUtc
        case .activeFeedDraft(let payload):
            return payload.updatedAtUtc
        case .hug(let payload):
            return payload.sentAtUtc
        case .participantName(let payload):
            return payload.updatedAtUtc
        }
    }
}

/// Platform-neutral representation of a single CloudKit-encrypted Zajedno record.
public struct ZajednoWireRecord: Equatable, Codable, Sendable {
    public static let currentWireSchemaVersion = 1

    public let schemaVersion: Int
    public let recordName: String
    public let kind: ZajednoEntityKind
    public let content: ZajednoRecordContent

    public init(
        schemaVersion: Int = ZajednoWireRecord.currentWireSchemaVersion,
        recordName: String,
        content: ZajednoRecordContent
    ) {
        self.schemaVersion = schemaVersion
        self.recordName = recordName
        self.kind = content.kind
        self.content = content
    }

    public var updatedAtUtc: Date { content.updatedAtUtc }

    public static func babyRecordName(sharedBabyId: UUID) -> String {
        "baby.\(sharedBabyId.uuidString)"
    }

    public static func eventRecordName(eventId: UUID) -> String {
        "event.\(eventId.uuidString)"
    }

    public static func sleepDraftRecordName(sharedBabyId: UUID) -> String {
        "active_sleep_draft.\(sharedBabyId.uuidString)"
    }

    public static func feedDraftRecordName(sharedBabyId: UUID) -> String {
        "active_feed_draft.\(sharedBabyId.uuidString)"
    }

    public static func hugRecordName(hugId: UUID) -> String {
        "hug.\(hugId.uuidString)"
    }

    public static func participantRecordName(participantId: String) -> String {
        "participant.\(participantId)"
    }

    /// Encodes the record's allow-listed content using `.secondsSince1970` so sub-second LWW timestamps stay lossless.
    public func encodePayloadJSON() throws -> Data {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .secondsSince1970
        encoder.outputFormatting = [.sortedKeys]
        switch content {
        case .baby(let payload):
            return try encoder.encode(payload)
        case .event(let payload):
            return try encoder.encode(payload)
        case .activeSleepDraft(let payload):
            return try encoder.encode(payload)
        case .activeFeedDraft(let payload):
            return try encoder.encode(payload)
        case .hug(let payload):
            return try encoder.encode(payload)
        case .participantName(let payload):
            return try encoder.encode(payload)
        }
    }

    /// Decodes a wire payload for the expected `ZajednoEntityKind`.
    public static func decodePayloadJSON(
        kind: ZajednoEntityKind,
        recordName: String,
        data: Data,
        schemaVersion: Int = currentWireSchemaVersion
    ) throws -> ZajednoWireRecord {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970
        let content: ZajednoRecordContent
        switch kind {
        case .baby:
            content = .baby(try decoder.decode(ZajednoBabyPayload.self, from: data))
        case .event:
            content = .event(try decoder.decode(ZajednoEventPayload.self, from: data))
        case .activeSleepDraft:
            content = .activeSleepDraft(try decoder.decode(ZajednoSleepDraftPayload.self, from: data))
        case .activeFeedDraft:
            content = .activeFeedDraft(try decoder.decode(ZajednoFeedDraftPayload.self, from: data))
        case .hug:
            content = .hug(try decoder.decode(ZajednoHugPayload.self, from: data))
        case .participantName:
            content = .participantName(try decoder.decode(ZajednoParticipantNamePayload.self, from: data))
        }
        return ZajednoWireRecord(schemaVersion: schemaVersion, recordName: recordName, content: content)
    }
}
