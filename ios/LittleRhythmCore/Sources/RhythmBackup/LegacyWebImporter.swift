import CryptoKit
import Foundation
import RhythmDomain

public enum LegacyWebImportError: Error, Equatable, Sendable {
    case payloadTooLarge(maxBytes: Int)
    case invalidJSON(String)
    case unsupportedApp(String)
    case unsupportedVersion(Int)
    case invalidRows([String])
}

public struct LegacyWebImportOptions: Equatable, Sendable {
    public var includeSampleData: Bool
    public var importCareTherapy: Bool
    public var importBabyProfile: Bool

    public init(
        includeSampleData: Bool = false,
        importCareTherapy: Bool = false,
        importBabyProfile: Bool = false
    ) {
        self.includeSampleData = includeSampleData
        self.importCareTherapy = importCareTherapy
        self.importBabyProfile = importBabyProfile
    }
}

public struct LegacyWebImportPreview: Equatable, Sendable {
    public let mappedEvents: [BabyEvent]
    public let mappedCareItems: [CareItem]
    public let mappedCareEntries: [CareEntry]
    public let babyProfilePatch: BabyProfile?
    public let sampleSkippedCount: Int
    public let duplicateCount: Int
    public let invalidRowCount: Int
    public let invalidRowMessages: [String]

    public var mappedEventCount: Int { mappedEvents.count }
    public var mappedCareEntryCount: Int { mappedCareEntries.count }
}

/// Imports v1 JSON backups exported from the legacy Mali Ritam web app (`app == "mali-ritam"`, `version == 1`).
public enum LegacyWebImporter {
    public static let expectedApp = "mali-ritam"
    public static let expectedVersion = 1
    public static let maxImportBytes = BackupCrypto.maxInputBytes

    public static func prepareImport(
        from data: Data,
        options: LegacyWebImportOptions = LegacyWebImportOptions(),
        existingLegacySourceIds: Set<String> = [],
        existingCareItems: [CareItem] = [],
        existingCareEntries: [CareEntry] = [],
        targetBabyId: UUID = BabyProfile.defaultBabyId,
        timeZone: TimeZone = .current,
        now: Date = Date()
    ) throws -> LegacyWebImportPreview {
        guard data.count <= maxImportBytes else {
            throw LegacyWebImportError.payloadTooLarge(maxBytes: maxImportBytes)
        }
        let rawPayload: RawLegacyBackupPayload
        do {
            rawPayload = try JSONDecoder().decode(RawLegacyBackupPayload.self, from: data)
        } catch {
            throw LegacyWebImportError.invalidJSON(error.localizedDescription)
        }

        guard rawPayload.app == expectedApp else {
            throw LegacyWebImportError.unsupportedApp(rawPayload.app)
        }
        guard rawPayload.version == expectedVersion else {
            throw LegacyWebImportError.unsupportedVersion(rawPayload.version)
        }

        let validator = EventValidator()
        let careValidator = CareValidator()

        var mappedEvents: [BabyEvent] = []
        var mappedCareItems: [CareItem] = []
        var mappedCareEntries: [CareEntry] = []
        var sampleSkippedCount = 0
        var duplicateCount = 0
        var invalidRowMessages: [String] = []

        var seenLegacySourceIds = existingLegacySourceIds
        let deletedLegacyIds = Set(
            (rawPayload.careTherapy?.deletedLegacyLogIds ?? [])
                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        )
        var existingCareIdempotencyKeys = Set(existingCareEntries.map(\.idempotencyKey))
        var seenCareEntryUUIDs = Set(existingCareEntries.map(\.id))
        var existingLegacyVitDIds = Set(
            existingCareEntries.compactMap { entry -> String? in
                guard let leg = entry.legacySourceId, leg.hasPrefix("web:vitd:") else { return nil }
                return String(leg.dropFirst("web:vitd:".count))
            }
        )

        // Track care item ID mapping from web string IDs to deterministic UUIDs
        var webItemIdToUUID: [String: UUID] = [:]
        var resolvedItemsByUUID: [UUID: CareItem] = [:]
        for item in existingCareItems {
            resolvedItemsByUUID[item.id] = item
        }

        if options.importCareTherapy, let ct = rawPayload.careTherapy {
            for rawItem in ct.items ?? [] {
                let trimmedRawItemId = rawItem.id.trimmingCharacters(in: .whitespacesAndNewlines)
                let cleanName = rawItem.name.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedRawItemId.isEmpty else {
                    invalidRowMessages.append("CareItem <empty>: missing id")
                    continue
                }
                guard !cleanName.isEmpty else {
                    invalidRowMessages.append("CareItem \(trimmedRawItemId): \(CareValidationError.emptyItemName)")
                    continue
                }
                guard cleanName.count <= CareValidator.maxItemNameLength else {
                    invalidRowMessages.append("CareItem \(trimmedRawItemId): \(CareValidationError.itemNameTooLong(max: CareValidator.maxItemNameLength))")
                    continue
                }

                let itemUUID = deterministicUUID(from: "care_item:\(trimmedRawItemId)")
                webItemIdToUUID[trimmedRawItemId] = itemUUID
                if resolvedItemsByUUID[itemUUID] == nil {
                    let createdAt = Date(timeIntervalSince1970: rawItem.createdAt / 1000.0)
                    let updatedAt = Date(timeIntervalSince1970: rawItem.updatedAt / 1000.0)
                    let cleanPedNote = rawItem.pediatricianNote?
                        .trimmingCharacters(in: .whitespacesAndNewlines)
                        .nonEmpty
                        .map { String($0.prefix(CareValidator.maxPediatricianNoteLength)) }

                    let item = CareItem(
                        id: itemUUID,
                        babyId: targetBabyId,
                        name: cleanName,
                        category: mapCareCategory(rawItem.category),
                        actionVerb: mapCareActionVerb(rawItem.actionVerb),
                        pediatricianNote: cleanPedNote,
                        isPinned: rawItem.pinned ?? true,
                        isArchived: rawItem.archived ?? false,
                        templateKey: mapCareTemplateKey(rawItem.templateKey),
                        createdAtUtc: createdAt,
                        updatedAtUtc: updatedAt,
                        revision: 1
                    )
                    resolvedItemsByUUID[itemUUID] = item
                    mappedCareItems.append(item)
                }
            }

            for rawEntry in ct.entries ?? [] {
                let trimmedEntryId = rawEntry.id.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedItemId = rawEntry.itemId.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedIdempotencyKey = rawEntry.idempotencyKey.trimmingCharacters(in: .whitespacesAndNewlines)
                let trimmedItemName = rawEntry.itemNameSnapshot.trimmingCharacters(in: .whitespacesAndNewlines)

                guard !trimmedEntryId.isEmpty else {
                    invalidRowMessages.append("CareEntry <empty>: missing id")
                    continue
                }
                guard !trimmedIdempotencyKey.isEmpty else {
                    invalidRowMessages.append("CareEntry \(trimmedEntryId): missing idempotencyKey")
                    continue
                }

                let entryUUID = deterministicUUID(from: "care_entry:\(trimmedEntryId)")
                if existingCareIdempotencyKeys.contains(trimmedIdempotencyKey)
                    || seenCareEntryUUIDs.contains(entryUUID) {
                    duplicateCount += 1
                    continue
                }

                guard !trimmedItemId.isEmpty else {
                    invalidRowMessages.append("CareEntry \(trimmedEntryId): missing itemId")
                    continue
                }
                guard !trimmedItemName.isEmpty else {
                    invalidRowMessages.append("CareEntry \(trimmedEntryId): \(CareValidationError.emptyItemName)")
                    continue
                }
                guard trimmedItemName.count <= CareValidator.maxItemNameLength else {
                    invalidRowMessages.append("CareEntry \(trimmedEntryId): \(CareValidationError.itemNameTooLong(max: CareValidator.maxItemNameLength))")
                    continue
                }

                let itemUUID = webItemIdToUUID[trimmedItemId]
                    ?? UUID(uuidString: trimmedItemId).flatMap { resolvedItemsByUUID[$0] != nil ? $0 : nil }
                    ?? deterministicUUID(from: "care_item:\(trimmedItemId)")
                guard resolvedItemsByUUID[itemUUID] != nil else {
                    invalidRowMessages.append("CareEntry \(trimmedEntryId): missing CareItem \(trimmedItemId)")
                    continue
                }

                let recordedAt = Date(timeIntervalSince1970: rawEntry.recordedAt / 1000.0)
                let createdAt = Date(timeIntervalSince1970: rawEntry.createdAt / 1000.0)
                let updatedAt = Date(timeIntervalSince1970: rawEntry.updatedAt / 1000.0)
                let cleanCaregiver = rawEntry.loggedByName?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
                    .map { String($0.prefix(CareValidator.maxCaregiverNameLength)) }
                let cleanNote = rawEntry.note?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
                    .map { String($0.prefix(CareValidator.maxEntryNoteLength)) }

                do {
                    let validated = try careValidator.validateEntry(
                        recordedAtUtc: recordedAt,
                        enteredTimeZoneId: timeZone.identifier,
                        loggedByName: cleanCaregiver,
                        note: cleanNote,
                        lastEntryForItem: nil,
                        bypassDuplicateGuard: true,
                        now: now
                    )

                    let cleanLegacyLogId = rawEntry.legacyLogId?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
                    if let legacyLogId = cleanLegacyLogId {
                        existingLegacyVitDIds.insert(legacyLogId)
                    }

                    let entry = CareEntry(
                        id: entryUUID,
                        babyId: targetBabyId,
                        itemId: itemUUID,
                        itemNameSnapshot: trimmedItemName,
                        categorySnapshot: mapCareCategory(rawEntry.categorySnapshot),
                        actionVerb: mapCareActionVerb(rawEntry.actionVerb),
                        recordedAtUtc: recordedAt,
                        enteredTimeZoneId: timeZone.identifier,
                        enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: recordedAt),
                        loggedByName: validated.loggedByName,
                        note: validated.note,
                        idempotencyKey: trimmedIdempotencyKey,
                        createdAtUtc: createdAt,
                        updatedAtUtc: updatedAt,
                        deletedAtUtc: nil,
                        revision: 1,
                        originDeviceId: nil,
                        legacySourceId: cleanLegacyLogId.map { "web:vitd:\($0)" } ?? "web:care_entry:\(trimmedEntryId)"
                    )
                    existingCareIdempotencyKeys.insert(entry.idempotencyKey)
                    seenCareEntryUUIDs.insert(entryUUID)
                    mappedCareEntries.append(entry)
                } catch {
                    invalidRowMessages.append("CareEntry \(trimmedEntryId): \(error)")
                }
            }
        }

        for log in rawPayload.logs {
            let trimmedLogId = log.id.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !trimmedLogId.isEmpty else {
                invalidRowMessages.append("Log <empty>: missing id")
                continue
            }

            let isSample = (log.isSample == true) || trimmedLogId.hasPrefix("demo_")
            if isSample && !options.includeSampleData {
                sampleSkippedCount += 1
                continue
            }

            if log.kind == "care" && log.careType == "vitamin_d" {
                guard options.importCareTherapy else { continue }
                let idempotencyKey = "legacy_vitd_\(trimmedLogId)"
                let entryUUID = deterministicUUID(from: "care_entry:\(idempotencyKey)")
                if deletedLegacyIds.contains(trimmedLogId)
                    || existingLegacyVitDIds.contains(trimmedLogId)
                    || existingCareIdempotencyKeys.contains(idempotencyKey)
                    || seenCareEntryUUIDs.contains(entryUUID) {
                    duplicateCount += 1
                    continue
                }

                guard let timeMs = log.time else {
                    invalidRowMessages.append("CareLog \(trimmedLogId): missing vitamin_d time")
                    continue
                }

                let recordedAt = Date(timeIntervalSince1970: timeMs / 1000.0)
                let cleanNote = log.note?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
                    .map { String($0.prefix(CareValidator.maxEntryNoteLength)) }
                do {
                    let validated = try careValidator.validateEntry(
                        recordedAtUtc: recordedAt,
                        enteredTimeZoneId: timeZone.identifier,
                        loggedByName: nil,
                        note: cleanNote,
                        lastEntryForItem: nil,
                        bypassDuplicateGuard: true,
                        now: now
                    )

                    let vitDItemUUID = webItemIdToUUID["care_item_vitamin_d"]
                        ?? existingCareItems.first(where: { $0.templateKey == .vitaminD })?.id
                        ?? deterministicUUID(from: "care_item:care_item_vitamin_d")

                    if resolvedItemsByUUID[vitDItemUUID] == nil {
                        let item = CareItem(
                            id: vitDItemUUID,
                            babyId: targetBabyId,
                            name: "Vitamin D",
                            category: .supplement,
                            actionVerb: .giving,
                            pediatricianNote: nil,
                            isPinned: true,
                            isArchived: false,
                            templateKey: .vitaminD,
                            createdAtUtc: now,
                            updatedAtUtc: now,
                            revision: 1
                        )
                        resolvedItemsByUUID[vitDItemUUID] = item
                        mappedCareItems.append(item)
                    }

                    let entry = CareEntry(
                        id: entryUUID,
                        babyId: targetBabyId,
                        itemId: vitDItemUUID,
                        itemNameSnapshot: "Vitamin D",
                        categorySnapshot: .supplement,
                        actionVerb: .giving,
                        recordedAtUtc: recordedAt,
                        enteredTimeZoneId: timeZone.identifier,
                        enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: recordedAt),
                        loggedByName: validated.loggedByName,
                        note: validated.note,
                        idempotencyKey: idempotencyKey,
                        createdAtUtc: recordedAt,
                        updatedAtUtc: log.updatedAt.map { Date(timeIntervalSince1970: $0 / 1000.0) } ?? recordedAt,
                        deletedAtUtc: nil,
                        revision: 1,
                        originDeviceId: nil,
                        legacySourceId: "web:vitd:\(trimmedLogId)"
                    )
                    existingCareIdempotencyKeys.insert(idempotencyKey)
                    existingLegacyVitDIds.insert(trimmedLogId)
                    seenCareEntryUUIDs.insert(entryUUID)
                    mappedCareEntries.append(entry)
                } catch {
                    invalidRowMessages.append("CareLog \(trimmedLogId): \(error)")
                }
                continue
            }

            let legacySourceId = "web:\(trimmedLogId)"
            if seenLegacySourceIds.contains(legacySourceId) {
                duplicateCount += 1
                continue
            }

            do {
                guard let event = try mapLogToEvent(
                    log,
                    legacySourceId: legacySourceId,
                    babyId: targetBabyId,
                    timeZone: timeZone
                ) else {
                    continue
                }
                try validator.validateEvent(event, now: now)
                seenLegacySourceIds.insert(legacySourceId)
                mappedEvents.append(event)
            } catch {
                invalidRowMessages.append("Log \(trimmedLogId): \(error)")
            }
        }

        var profilePatch: BabyProfile?
        if options.importBabyProfile,
           let rawProfile = rawPayload.profile,
           rawProfile.isSampleData != true || options.includeSampleData {
            let cleanNick = rawProfile.name?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
                .map { String($0.prefix(EventValidator.maxNicknameLength)) }
            let cleanBirth = rawProfile.birthDate?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
            let validatedBirth = cleanBirth.flatMap {
                DevelopmentalStage.parseIsoCalendarDate($0, in: timeZone) != nil ? $0 : nil
            }
            let mode: FeedingMode
            switch rawProfile.feedingMode {
            case "breastfeeding": mode = .breastfeeding
            case "formula": mode = .formula
            default: mode = .combo
            }
            let unit: VolumeUnit = (rawProfile.volumeUnit == "oz") ? .oz : .ml
            profilePatch = BabyProfile(
                id: targetBabyId,
                nickname: cleanNick,
                birthDateIso: validatedBirth,
                manualStage: nil,
                feedingMode: mode,
                volumeUnit: unit,
                createdAtUtc: now,
                updatedAtUtc: now,
                archivedAtUtc: nil
            )
        }

        return LegacyWebImportPreview(
            mappedEvents: mappedEvents,
            mappedCareItems: mappedCareItems,
            mappedCareEntries: mappedCareEntries,
            babyProfilePatch: profilePatch,
            sampleSkippedCount: sampleSkippedCount,
            duplicateCount: duplicateCount,
            invalidRowCount: invalidRowMessages.count,
            invalidRowMessages: invalidRowMessages
        )
    }

    public static func commitImport(
        _ preview: LegacyWebImportPreview,
        into repository: any EventRepository,
        failOnInvalidRows: Bool = false
    ) async throws -> ImportedBatchResult {
        if failOnInvalidRows && preview.invalidRowCount > 0 {
            throw LegacyWebImportError.invalidRows(preview.invalidRowMessages)
        }
        return try await repository.importBatchAtomically(
            events: preview.mappedEvents,
            careItems: preview.mappedCareItems,
            careEntries: preview.mappedCareEntries,
            babyProfilePatch: preview.babyProfilePatch
        )
    }

    // MARK: - Private Mapping Helpers

    private static func mapLogToEvent(
        _ log: RawLegacyLog,
        legacySourceId: String,
        babyId: UUID,
        timeZone: TimeZone
    ) throws -> BabyEvent? {
        let cleanNote = log.note?.trimmingCharacters(in: .whitespacesAndNewlines).nonEmpty
            .map { String($0.prefix(EventValidator.maxNoteLength)) }
        let updatedAt: Date

        switch log.kind {
        case "sleep":
            guard let startMs = log.startTime, let endMs = log.endTime else {
                throw LegacyWebImportError.invalidRows(["Missing sleep timestamps"])
            }
            let occurred = Date(timeIntervalSince1970: startMs / 1000.0)
            let ended = Date(timeIntervalSince1970: endMs / 1000.0)
            updatedAt = log.updatedAt.map { Date(timeIntervalSince1970: $0 / 1000.0) } ?? occurred
            let tags = (log.tags ?? []).compactMap(SleepTag.init(rawValue:))
            return BabyEvent(
                id: deterministicUUID(from: legacySourceId),
                babyId: babyId,
                occurredAtUtc: occurred,
                enteredTimeZoneId: timeZone.identifier,
                enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurred),
                payload: .sleep(SleepDetails(endedAtUtc: ended, tags: tags, note: cleanNote)),
                createdAtUtc: occurred,
                updatedAtUtc: updatedAt,
                deletedAtUtc: nil,
                revision: 1,
                originDeviceId: nil,
                legacySourceId: legacySourceId
            )

        case "feed":
            guard let startMs = log.startTime else {
                throw LegacyWebImportError.invalidRows(["Missing feed startTime"])
            }
            let occurred = Date(timeIntervalSince1970: startMs / 1000.0)
            let ended = log.endTime.map { Date(timeIntervalSince1970: $0 / 1000.0) }
            updatedAt = log.updatedAt.map { Date(timeIntervalSince1970: $0 / 1000.0) } ?? occurred
            let method = log.feedType.flatMap(FeedMethod.init(rawValue:))
            let leftSec = log.leftDurationSec
            let rightSec = log.rightDurationSec
            let breastSide: BreastSide?
            if method == .breast {
                if let l = leftSec, l > 0, let r = rightSec, r > 0 {
                    breastSide = .both
                } else if let rawSide = log.lastSide.flatMap(BreastSide.init(rawValue:)) {
                    breastSide = rawSide
                } else {
                    breastSide = nil
                }
            } else {
                breastSide = nil
            }
            let bottleContent = (method == .bottle) ? log.bottleContent.flatMap(BottleContent.init(rawValue:)) : nil
            let volumeMl = (method == .bottle) ? log.volumeMl : nil
            return BabyEvent(
                id: deterministicUUID(from: legacySourceId),
                babyId: babyId,
                occurredAtUtc: occurred,
                enteredTimeZoneId: timeZone.identifier,
                enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurred),
                payload: .feed(FeedDetails(
                    method: method,
                    breastSide: breastSide,
                    leftDurationSeconds: method == .breast ? leftSec : nil,
                    rightDurationSeconds: method == .breast ? rightSec : nil,
                    endedAtUtc: ended,
                    bottleContent: bottleContent,
                    volumeMl: volumeMl,
                    note: cleanNote
                )),
                createdAtUtc: occurred,
                updatedAtUtc: updatedAt,
                deletedAtUtc: nil,
                revision: 1,
                originDeviceId: nil,
                legacySourceId: legacySourceId
            )

        case "diaper":
            guard let timeMs = log.time else {
                throw LegacyWebImportError.invalidRows(["Missing diaper time"])
            }
            let occurred = Date(timeIntervalSince1970: timeMs / 1000.0)
            updatedAt = log.updatedAt.map { Date(timeIntervalSince1970: $0 / 1000.0) } ?? occurred
            let diaperType = log.diaperType.flatMap(DiaperType.init(rawValue:))
            let rawStool = log.stoolNote.flatMap(StoolNote.init(rawValue:))
            let stoolNote = (diaperType == .dirty || diaperType == .both) ? rawStool : nil
            return BabyEvent(
                id: deterministicUUID(from: legacySourceId),
                babyId: babyId,
                occurredAtUtc: occurred,
                enteredTimeZoneId: timeZone.identifier,
                enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurred),
                payload: .diaper(DiaperDetails(
                    diaperType: diaperType,
                    stoolNote: stoolNote,
                    note: cleanNote
                )),
                createdAtUtc: occurred,
                updatedAtUtc: updatedAt,
                deletedAtUtc: nil,
                revision: 1,
                originDeviceId: nil,
                legacySourceId: legacySourceId
            )

        case "care":
            guard log.careType == "tummy_time" else {
                return nil
            }
            guard let timeMs = log.time else {
                throw LegacyWebImportError.invalidRows(["Missing tummy_time time"])
            }
            let occurred = Date(timeIntervalSince1970: timeMs / 1000.0)
            updatedAt = log.updatedAt.map { Date(timeIntervalSince1970: $0 / 1000.0) } ?? occurred
            let mins = log.durationMin ?? 3
            return BabyEvent(
                id: deterministicUUID(from: legacySourceId),
                babyId: babyId,
                occurredAtUtc: occurred,
                enteredTimeZoneId: timeZone.identifier,
                enteredUtcOffsetSeconds: timeZone.secondsFromGMT(for: occurred),
                payload: .tummyTime(TummyTimeDetails(durationMinutes: mins, note: cleanNote)),
                createdAtUtc: occurred,
                updatedAtUtc: updatedAt,
                deletedAtUtc: nil,
                revision: 1,
                originDeviceId: nil,
                legacySourceId: legacySourceId
            )

        default:
            return nil
        }
    }

    private static func mapCareCategory(_ raw: String?) -> CareCategory? {
        switch raw {
        case "nega_koze": return .skinCare
        case "kapi": return .drops
        case "dodatak_ishrani": return .supplement
        case "lek": return .medication
        case "ostalo": return .other
        default: return nil
        }
    }

    private static func mapCareActionVerb(_ raw: String) -> CareActionVerb {
        raw == "nanosenje" ? .applying : .giving
    }

    private static func mapCareTemplateKey(_ raw: String?) -> CareTemplateKey? {
        switch raw {
        case "vitamin_d": return .vitaminD
        case "pelenska_krema": return .diaperCream
        case "fizioloski_nos": return .salineNose
        default: return nil
        }
    }

    private static func deterministicUUID(from seed: String) -> UUID {
        let digest = SHA256.hash(data: Data(seed.utf8))
        var bytes = Array(digest.prefix(16))
        bytes[6] = (bytes[6] & 0x0F) | 0x40
        bytes[8] = (bytes[8] & 0x3F) | 0x80
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3],
            bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11],
            bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}

// MARK: - Raw Legacy Web JSON Decoders

private struct RawLegacyBackupPayload: Decodable {
    let app: String
    let version: Int
    let exportedAt: String?
    let profile: RawLegacyProfile?
    let logs: [RawLegacyLog]
    let careTherapy: RawLegacyCareTherapy?
}

private struct RawLegacyProfile: Decodable {
    let name: String?
    let birthDate: String?
    let feedingMode: String?
    let volumeUnit: String?
    let isSampleData: Bool?
}

private struct RawLegacyLog: Decodable {
    let id: String
    let kind: String
    let startTime: Double?
    let endTime: Double?
    let time: Double?
    let tags: [String]?
    let feedType: String?
    let lastSide: String?
    let leftDurationSec: Int?
    let rightDurationSec: Int?
    let bottleContent: String?
    let volumeMl: Int?
    let diaperType: String?
    let stoolNote: String?
    let careType: String?
    let durationMin: Int?
    let note: String?
    let updatedAt: Double?
    let isSample: Bool?
}

private struct RawLegacyCareTherapy: Decodable {
    let items: [RawLegacyCareItem]?
    let entries: [RawLegacyCareEntry]?
    let deletedLegacyLogIds: [String]?
}

private struct RawLegacyCareItem: Decodable {
    let id: String
    let name: String
    let category: String?
    let actionVerb: String
    let pediatricianNote: String?
    let pinned: Bool?
    let archived: Bool?
    let templateKey: String?
    let createdAt: Double
    let updatedAt: Double
}

private struct RawLegacyCareEntry: Decodable {
    let id: String
    let itemId: String
    let itemNameSnapshot: String
    let categorySnapshot: String?
    let actionVerb: String
    let recordedAt: Double
    let createdAt: Double
    let updatedAt: Double
    let loggedByName: String?
    let note: String?
    let idempotencyKey: String
    let legacyLogId: String?
}

private extension String {
    var nonEmpty: String? {
        isEmpty ? nil : self
    }
}
