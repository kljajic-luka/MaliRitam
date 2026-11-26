import Foundation
import RhythmDomain
import RhythmSharedBridge

public enum BackupRestoreMode: String, Codable, Sendable {
    case merge
    case replaceAll = "replace_all"
}

public enum JSONBackupError: Error, Equatable, Sendable {
    case passphraseRequired
    case payloadTooLarge(maxBytes: Int)
    case unsupportedApp(String)
    case unsupportedSchemaVersion(Int)
    case invalidPayload(String)
    case validationFailed(String)
}

public struct LittleRhythmBackupV2: Codable, Equatable, Sendable {
    public let app: String
    public let schemaVersion: Int
    public let exportedAtUtc: Date
    public let appVersion: String
    public let babies: [BabyProfile]
    public let events: [BabyEvent]
    public let careItems: [CareItem]
    public let careEntries: [CareEntry]
    public let preferences: UserPreferences

    public init(
        app: String = JSONBackupCodec.appIdentifier,
        schemaVersion: Int = JSONBackupCodec.currentSchemaVersion,
        exportedAtUtc: Date,
        appVersion: String = "1.0",
        babies: [BabyProfile],
        events: [BabyEvent],
        careItems: [CareItem],
        careEntries: [CareEntry],
        preferences: UserPreferences
    ) {
        self.app = app
        self.schemaVersion = schemaVersion
        self.exportedAtUtc = exportedAtUtc
        self.appVersion = appVersion
        self.babies = babies
        self.events = events
        self.careItems = careItems
        self.careEntries = careEntries
        self.preferences = preferences
    }
}

public struct DecodedBackupPreview: Equatable, Sendable {
    public let payload: LittleRhythmBackupV2
    public let wasEncrypted: Bool
    public let babyCount: Int
    public let eventCount: Int
    public let careItemCount: Int
    public let careEntryCount: Int

    public init(
        payload: LittleRhythmBackupV2, wasEncrypted: Bool,
        babyCount: Int, eventCount: Int, careItemCount: Int, careEntryCount: Int
    ) {
        self.payload = payload
        self.wasEncrypted = wasEncrypted
        self.babyCount = babyCount
        self.eventCount = eventCount
        self.careItemCount = careItemCount
        self.careEntryCount = careEntryCount
    }
}

public struct BackupRestoreResult: Equatable, Sendable {
    public let mode: BackupRestoreMode
    public let restoredBabies: Int
    public let restoredEvents: Int
    public let restoredCareItems: Int
    public let restoredCareEntries: Int

    public init(
        mode: BackupRestoreMode, restoredBabies: Int, restoredEvents: Int,
        restoredCareItems: Int, restoredCareEntries: Int
    ) {
        self.mode = mode
        self.restoredBabies = restoredBabies
        self.restoredEvents = restoredEvents
        self.restoredCareItems = restoredCareItems
        self.restoredCareEntries = restoredCareEntries
    }
}

public enum JSONBackupCodec {
    public static let appIdentifier = "little-rhythm-ios"
    public static let currentSchemaVersion = 2
    public static let maxImportBytes = BackupCrypto.maxInputBytes

    /// Exports all persistent babies, active events, Nega i terapija items/entries, and preferences.
    /// Never exports transient active timer drafts (`ActiveSleepDraft` / `ActiveFeedDraft`).
    public static func exportBackup(
        from repository: any EventRepository & CareRepository,
        appVersion: String = "1.0",
        now: Date = Date(),
        passphrase: String? = nil
    ) async throws -> Data {
        let babies = try await repository.fetchBabies()
        let events = try await repository.fetchAllEvents(includeDeleted: false)
        let prefs = (try await repository.loadPreferences()).strippedForBackup()

        var allCareItems: [CareItem] = []
        var allCareEntries: [CareEntry] = []
        for baby in babies {
            let items = try await repository.fetchCareItems(babyId: baby.id, includeArchived: true)
            let entries = try await repository.fetchCareEntries(
                babyId: baby.id,
                itemId: nil,
                from: nil,
                to: nil,
                includeDeleted: false
            )
            allCareItems.append(contentsOf: items)
            allCareEntries.append(contentsOf: entries)
        }

        let payload = LittleRhythmBackupV2(
            exportedAtUtc: now,
            appVersion: appVersion,
            babies: babies,
            events: events,
            careItems: allCareItems,
            careEntries: allCareEntries,
            preferences: prefs
        )

        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let plainData = try encoder.encode(payload)

        if let passphrase, !passphrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return try BackupCrypto.encrypt(plaintext: plainData, passphrase: passphrase)
        }
        return plainData
    }

    public static func decodeAndValidate(
        _ data: Data,
        passphrase: String? = nil,
        mode: BackupRestoreMode? = nil,
        now: Date = Date(),
        timeZone: TimeZone = .current
    ) throws -> DecodedBackupPreview {
        guard data.count <= maxImportBytes else {
            throw JSONBackupError.payloadTooLarge(maxBytes: maxImportBytes)
        }
        let wasEncrypted = BackupCrypto.isEncryptedBackup(data)
        let plainData = try decryptIfNeeded(data, wasEncrypted: wasEncrypted, passphrase: passphrase)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let payload: LittleRhythmBackupV2
        do {
            payload = try decoder.decode(LittleRhythmBackupV2.self, from: plainData)
        } catch {
            throw JSONBackupError.invalidPayload("Could not decode backup JSON: \(error.localizedDescription)")
        }

        guard payload.app == appIdentifier else { throw JSONBackupError.unsupportedApp(payload.app) }
        guard payload.schemaVersion == currentSchemaVersion else {
            throw JSONBackupError.unsupportedSchemaVersion(payload.schemaVersion)
        }

        let sanitizedBabies = try validateEntities(payload: payload, mode: mode, now: now, timeZone: timeZone)
        let sanitizedPayload = LittleRhythmBackupV2(
            app: payload.app,
            schemaVersion: payload.schemaVersion,
            exportedAtUtc: payload.exportedAtUtc,
            appVersion: payload.appVersion,
            babies: sanitizedBabies,
            events: payload.events,
            careItems: payload.careItems,
            careEntries: payload.careEntries,
            preferences: payload.preferences.strippedForBackup()
        )
        return DecodedBackupPreview(
            payload: sanitizedPayload,
            wasEncrypted: wasEncrypted,
            babyCount: sanitizedPayload.babies.count,
            eventCount: sanitizedPayload.events.count,
            careItemCount: sanitizedPayload.careItems.count,
            careEntryCount: sanitizedPayload.careEntries.count
        )
    }

    private static func decryptIfNeeded(_ data: Data, wasEncrypted: Bool, passphrase: String?) throws -> Data {
        guard wasEncrypted else { return data }
        guard let passphrase, !passphrase.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw JSONBackupError.passphraseRequired
        }
        let plainData = try BackupCrypto.decrypt(encryptedData: data, passphrase: passphrase)
        guard plainData.count <= maxImportBytes else {
            throw JSONBackupError.payloadTooLarge(maxBytes: maxImportBytes)
        }
        return plainData
    }

    private static func validateEntities(
        payload: LittleRhythmBackupV2,
        mode: BackupRestoreMode?,
        now: Date,
        timeZone: TimeZone
    ) throws -> [BabyProfile] {
        let eventValidator = EventValidator()
        let careValidator = CareValidator()
        do {
            let sanitizedBabies = try payload.babies.map {
                try eventValidator.validateBabyProfile($0, now: now, timeZone: timeZone)
            }
            for event in payload.events { try eventValidator.validateEvent(event, now: now) }
            for item in payload.careItems {
                _ = try careValidator.validateItem(name: item.name, pediatricianNote: item.pediatricianNote)
            }
            for entry in payload.careEntries {
                try validateCareEntry(entry, validator: careValidator, now: now)
            }
            if mode != .merge {
                try validateReferentialIntegrity(payload: payload, sanitizedBabies: sanitizedBabies)
            }
            return sanitizedBabies
        } catch let error as JSONBackupError {
            throw error
        } catch {
            throw JSONBackupError.validationFailed("\(error)")
        }
    }

    private static func validateCareEntry(_ entry: CareEntry, validator: CareValidator, now: Date) throws {
        let trimmedSnapshot = entry.itemNameSnapshot.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSnapshot.isEmpty else { throw CareValidationError.emptyItemName }
        guard trimmedSnapshot.count <= CareValidator.maxItemNameLength else {
            throw CareValidationError.itemNameTooLong(max: CareValidator.maxItemNameLength)
        }
        guard !entry.idempotencyKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw JSONBackupError.validationFailed("CareEntry \(entry.id.uuidString): empty idempotencyKey")
        }
        _ = try validator.validateEntry(
            recordedAtUtc: entry.recordedAtUtc,
            enteredTimeZoneId: entry.enteredTimeZoneId,
            loggedByName: entry.loggedByName,
            note: entry.note,
            lastEntryForItem: nil,
            bypassDuplicateGuard: true,
            now: now
        )
    }

    private static func validateReferentialIntegrity(
        payload: LittleRhythmBackupV2,
        sanitizedBabies: [BabyProfile]
    ) throws {
        let validBabyIds = sanitizedBabies.isEmpty ? Set([BabyProfile.defaultBabyId]) : Set(sanitizedBabies.map(\.id))
        let validCareItemIds = Set(payload.careItems.map(\.id))
        for event in payload.events where !validBabyIds.contains(event.babyId) {
            throw JSONBackupError.validationFailed("Event \(event.id.uuidString): unknown babyId")
        }
        for item in payload.careItems where !validBabyIds.contains(item.babyId) {
            throw JSONBackupError.validationFailed("CareItem \(item.id.uuidString): unknown babyId")
        }
        for entry in payload.careEntries {
            guard validBabyIds.contains(entry.babyId) else {
                throw JSONBackupError.validationFailed("CareEntry \(entry.id.uuidString): unknown babyId")
            }
            guard validCareItemIds.contains(entry.itemId) else {
                throw JSONBackupError.validationFailed("CareEntry \(entry.id.uuidString): unknown itemId")
            }
        }
    }

    public static func applyRestore(
        _ preview: DecodedBackupPreview,
        mode: BackupRestoreMode,
        to repository: any EventRepository,
        widgetProjectionStore: WidgetProjectionStore? = nil
    ) async throws -> BackupRestoreResult {
        let payload = preview.payload
        switch mode {
        case .merge:
            let stats = try await repository.mergeBackupDataAtomically(
                babies: payload.babies,
                events: payload.events,
                careItems: payload.careItems,
                careEntries: payload.careEntries
            )
            return BackupRestoreResult(
                mode: .merge,
                restoredBabies: stats.insertedBabies + stats.updatedBabies,
                restoredEvents: stats.insertedEvents + stats.updatedEvents,
                restoredCareItems: stats.insertedCareItems + stats.updatedCareItems,
                restoredCareEntries: stats.insertedCareEntries + stats.updatedCareEntries
            )

        case .replaceAll:
            try await repository.replaceAllDataAtomically(
                babies: payload.babies,
                events: payload.events,
                careItems: payload.careItems,
                careEntries: payload.careEntries,
                preferences: payload.preferences
            )
            if !payload.preferences.homeWidgetEnabled {
                try? await widgetProjectionStore?.purge()
            }
            return BackupRestoreResult(
                mode: .replaceAll,
                restoredBabies: payload.babies.count,
                restoredEvents: payload.events.count,
                restoredCareItems: payload.careItems.count,
                restoredCareEntries: payload.careEntries.count
            )
        }
    }
}
