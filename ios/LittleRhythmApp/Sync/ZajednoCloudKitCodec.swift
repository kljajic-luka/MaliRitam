import Foundation
import LittleRhythmCore
import OSLog

enum ZajednoSyncLog {
    private static let logger = Logger(subsystem: "com.kljaja.littlerhythm", category: "sync")

    static func info(_ event: StaticString) {
        logger.info("zajedno_event op=\(event, privacy: .private)")
    }

    static func info(_ event: StaticString, count: Int) {
        logger.info("zajedno_event op=\(event, privacy: .private) count=\(count, privacy: .private)")
    }

    static func notice(_ event: StaticString, reason: String) {
        logger.notice("zajedno_notice op=\(event, privacy: .private) reason=\(reason, privacy: .private)")
    }

    static func error(_ event: StaticString, error: any Error) {
        let nsError = error as NSError
        logger.error(
            "zajedno_error op=\(event, privacy: .private) domain=\(nsError.domain, privacy: .private) code=\(nsError.code, privacy: .private)"
        )
    }
}

/// Transfers non-Sendable CloudKit values safely between actor and delegate closures.
struct ZajednoUncheckedBox<Value>: @unchecked Sendable {
    let value: Value
}

#if canImport(CloudKit)
import CloudKit

enum ZajednoCloudKitCodec {
    static let defaultContainerIdentifier = "iCloud.com.kljaja.littlerhythm"
    static let customZoneName = "ZajednoSharedV1"
    static let recordType = "ZajednoItem"
    static let shareTitle = "Mali Ritam · Zajedno"

    private static let schemaVersionField = "schemaVersion"
    private static let entityKindField = "entityKind"
    private static let payloadJsonField = "payloadJson"
    private static let sharedBabyIdShareField = "sharedBabyId"

    static func resolveContainerIdentifier(bundle: Bundle = .main) -> String {
        guard let raw = bundle.object(forInfoDictionaryKey: "LittleRhythmICloudContainerIdentifier") as? String else {
            return defaultContainerIdentifier
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !trimmed.contains("$(") else {
            return defaultContainerIdentifier
        }
        return trimmed
    }

    static func zoneID(for config: ZajednoSyncConfig) -> CKRecordZone.ID {
        CKRecordZone.ID(zoneName: config.zoneName, ownerName: config.ownerName)
    }

    static func encodeRecord(
        _ wireRecord: ZajednoWireRecord,
        zoneID: CKRecordZone.ID,
        existingRecord: CKRecord? = nil
    ) throws -> CKRecord {
        let payloadData = try wireRecord.encodePayloadJSON()
        let recordID = CKRecord.ID(recordName: wireRecord.recordName, zoneID: zoneID)
        let record = existingRecord ?? CKRecord(recordType: recordType, recordID: recordID)
        record.encryptedValues[schemaVersionField] = Int64(wireRecord.schemaVersion)
        record.encryptedValues[entityKindField] = wireRecord.kind.rawValue
        record.encryptedValues[payloadJsonField] = payloadData
        return record
    }

    static func decodeRecord(_ record: CKRecord) -> ZajednoWireRecord? {
        guard record.recordType == recordType,
            let entityKindRaw = record.encryptedValues[entityKindField] as? String,
            let kind = ZajednoEntityKind.allowListed(entityType: entityKindRaw),
            let payloadData = record.encryptedValues[payloadJsonField] as? Data
        else {
            return nil
        }
        let versionNumber: Int? =
            (record.encryptedValues[schemaVersionField] as? NSNumber)?.intValue
            ?? (record.encryptedValues[schemaVersionField] as? Int64).map(Int.init)
        let schemaVersion = versionNumber ?? ZajednoWireRecord.currentWireSchemaVersion
        return try? ZajednoWireRecord.decodePayloadJSON(
            kind: kind,
            recordName: record.recordID.recordName,
            data: payloadData,
            schemaVersion: schemaVersion
        )
    }

    static func setSharedBabyId(_ sharedBabyId: UUID, on share: CKShare) {
        share[CKShare.SystemFieldKey.title] = shareTitle
        share.encryptedValues[sharedBabyIdShareField] = sharedBabyId.uuidString
    }

    static func readSharedBabyId(from share: CKShare?) -> UUID? {
        guard let raw = share?.encryptedValues[sharedBabyIdShareField] as? String else {
            return nil
        }
        return UUID(uuidString: raw)
    }

    static func archiveShareSystemFields(_ share: CKShare) -> Data {
        let archiver = NSKeyedArchiver(requiringSecureCoding: true)
        share.encodeSystemFields(with: archiver)
        archiver.finishEncoding()
        return archiver.encodedData
    }

    static func unarchiveShareSystemFields(_ data: Data) -> CKShare? {
        guard let unarchiver = try? NSKeyedUnarchiver(forReadingFrom: data) else {
            return nil
        }
        unarchiver.requiresSecureCoding = true
        return CKShare(coder: unarchiver)
    }

    static func unavailableReason(for status: CKAccountStatus) -> ZajednoUnavailableReason? {
        switch status {
        case .available:
            return nil
        case .noAccount:
            return .noICloudAccount
        case .restricted:
            return .restricted
        case .couldNotDetermine, .temporarilyUnavailable:
            return .temporarilyUnavailable
        @unknown default:
            return .temporarilyUnavailable
        }
    }
}
#endif
