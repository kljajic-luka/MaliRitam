#if canImport(CryptoKit)
import Foundation
import Testing
@testable import LittleRhythmCore

@Suite("BackupCrypto, JSONBackupCodec, LegacyWebImporter & NaraHuckleberryCSVImporter")
struct BackupAndImportTests {
    @Test("Unencrypted JSON v2 backup round-trips babies, events, care, and prefs while excluding active drafts")
    func unencryptedJSONV2RoundTrip() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 10, minute: 0)
        let store = try SQLiteEventStore(inMemory: true)
        _ = try await store.saveBabyProfile(BabyProfile(
            nickname: "Zvezda",
            birthDateIso: "2026-10-15",
            feedingMode: .combo,
            volumeUnit: .ml,
            createdAtUtc: t0,
            updatedAtUtc: t0
        ))
        let event = SyntheticFixtures.makeEvent(
            occurredAtUtc: t0,
            payload: .tummyTime(TummyTimeDetails(durationMinutes: 5, note: "Na prostirci"))
        )
        try await store.saveNewEvent(event)
        try await store.saveActiveSleepDraft(ActiveSleepDraft(
            startedAtUtc: t0.addingTimeInterval(300),
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: t0.addingTimeInterval(300)
        ))
        let careItem = CareItem(name: "Vitamin D", category: .supplement, actionVerb: .giving, createdAtUtc: t0, updatedAtUtc: t0)
        _ = try await store.saveCareItem(careItem)
        let careEntry = CareEntry(
            itemId: careItem.id,
            itemNameSnapshot: "Vitamin D",
            categorySnapshot: .supplement,
            actionVerb: .giving,
            recordedAtUtc: t0,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: t0,
            updatedAtUtc: t0
        )
        _ = try await store.saveCareEntry(careEntry)
        try await store.savePreferences(UserPreferences(hasCompletedOnboarding: true, optionalBabyNickname: "Zvezda"))

        let exportedData = try await JSONBackupCodec.exportBackup(from: store, now: t0.addingTimeInterval(600))
        #expect(!BackupCrypto.isEncryptedBackup(exportedData))

        let preview = try JSONBackupCodec.decodeAndValidate(exportedData, now: t0.addingTimeInterval(600))
        #expect(preview.wasEncrypted == false)
        #expect(preview.babyCount == 1)
        #expect(preview.eventCount == 1)
        #expect(preview.careItemCount == 1)
        #expect(preview.careEntryCount == 1)

        let targetStore = try SQLiteEventStore(inMemory: true)
        let result = try await JSONBackupCodec.applyRestore(preview, mode: .replaceAll, to: targetStore)
        #expect(result.restoredEvents == 1)
        #expect(try await targetStore.fetchActiveSleepDraft() == nil)
        #expect(try await targetStore.fetchActiveEvents().first == event)
        #expect(try await targetStore.fetchCareEntries(babyId: BabyProfile.defaultBabyId).first == careEntry)
    }

    @Test("BackupCrypto AES-GCM + PBKDF2-HMAC-SHA256 encrypts, decrypts, and rejects wrong passphrase or tampering")
    func backupCryptoRoundTripAndTamperRejection() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let store = try SQLiteEventStore(inMemory: true)
        let event = SyntheticFixtures.makeEvent(occurredAtUtc: t0, payload: .diaper(DiaperDetails(diaperType: .wet)))
        try await store.saveNewEvent(event)

        let encrypted = try await JSONBackupCodec.exportBackup(from: store, now: t0, passphrase: "tajna-lozinka-123")
        #expect(BackupCrypto.isEncryptedBackup(encrypted))

        let envelope = try JSONDecoder().decode(EncryptedBackupEnvelope.self, from: encrypted)
        #expect(envelope.format == "little-rhythm-encrypted-backup")
        #expect(envelope.version == 1)
        #expect(envelope.kdf == "pbkdf2-sha256")
        #expect(envelope.iterations == 600_000)

        // Missing passphrase
        #expect(throws: JSONBackupError.passphraseRequired) {
            _ = try JSONBackupCodec.decodeAndValidate(encrypted, passphrase: nil, now: t0)
        }

        // Wrong passphrase
        #expect(throws: BackupCryptoError.authenticationFailed) {
            _ = try JSONBackupCodec.decodeAndValidate(encrypted, passphrase: "pogresna-lozinka", now: t0)
        }

        // Tampered tag/ciphertext
        var tamperedEnvelope = envelope
        let tamperedTag = Data(repeating: 0xAA, count: 16).base64EncodedString()
        tamperedEnvelope = EncryptedBackupEnvelope(
            format: envelope.format,
            version: envelope.version,
            kdf: envelope.kdf,
            iterations: envelope.iterations,
            saltB64: envelope.saltB64,
            nonceB64: envelope.nonceB64,
            ciphertextB64: envelope.ciphertextB64,
            tagB64: tamperedTag
        )
        let tamperedData = try JSONEncoder().encode(tamperedEnvelope)
        #expect(throws: BackupCryptoError.authenticationFailed) {
            _ = try BackupCrypto.decrypt(encryptedData: tamperedData, passphrase: "tajna-lozinka-123")
        }

        // Tampered iterations overflow (> UInt32.max and > maxPbkdf2Iterations) must throw invalidEnvelope cleanly without trapping
        for maliciousIterations in [6_000_000, 5_000_000_000] {
            let overflowEnvelope = EncryptedBackupEnvelope(
                format: envelope.format,
                version: envelope.version,
                kdf: envelope.kdf,
                iterations: maliciousIterations,
                saltB64: envelope.saltB64,
                nonceB64: envelope.nonceB64,
                ciphertextB64: envelope.ciphertextB64,
                tagB64: envelope.tagB64
            )
            let overflowData = try JSONEncoder().encode(overflowEnvelope)
            #expect(throws: BackupCryptoError.invalidEnvelope("Unsupported or corrupted envelope parameters")) {
                _ = try BackupCrypto.decrypt(encryptedData: overflowData, passphrase: "tajna-lozinka-123")
            }
        }

        // Valid passphrase decrypts cleanly
        let preview = try JSONBackupCodec.decodeAndValidate(encrypted, passphrase: "tajna-lozinka-123", now: t0)
        #expect(preview.wasEncrypted == true)
        #expect(preview.eventCount == 1)
    }

    @Test("Merge deduplicates by higher revision and Replace rolls back atomically on failure")
    func mergeHigherRevisionAndReplaceRollback() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let sharedId = UUID()
        let localEvent = SyntheticFixtures.makeEvent(
            id: sharedId,
            occurredAtUtc: t0,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 80)),
            revision: 1
        )
        let backupEvent = SyntheticFixtures.makeEvent(
            id: sharedId,
            occurredAtUtc: t0,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 120)),
            updatedAtUtc: t0.addingTimeInterval(60),
            revision: 3
        )

        let store = try SQLiteEventStore(inMemory: true)
        try await store.saveNewEvent(localEvent)

        let payload = LittleRhythmBackupV2(
            exportedAtUtc: t0.addingTimeInterval(60),
            babies: [BabyProfile(createdAtUtc: t0, updatedAtUtc: t0)],
            events: [backupEvent],
            careItems: [],
            careEntries: [],
            preferences: UserPreferences()
        )
        let preview = DecodedBackupPreview(payload: payload, wasEncrypted: false, babyCount: 1, eventCount: 1, careItemCount: 0, careEntryCount: 0)
        let mergeResult = try await JSONBackupCodec.applyRestore(preview, mode: .merge, to: store)
        #expect(mergeResult.restoredEvents == 1)
        let fetched = try await store.fetchEvent(id: sharedId)
        if case let .feed(details) = fetched?.payload {
            #expect(details.volumeMl == 120)
        } else {
            Issue.record("Expected updated feed")
        }

        // Replace All failure (e.g. FK violation for missing babyId) rolls back existing data intact
        let orphanEvent = BabyEvent(
            babyId: UUID(), // Non-existent babyId triggers FK constraint error inside replace transaction
            occurredAtUtc: t0,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            payload: .diaper(DiaperDetails(diaperType: .wet)),
            createdAtUtc: t0,
            updatedAtUtc: t0
        )
        let badPayload = LittleRhythmBackupV2(
            exportedAtUtc: t0,
            babies: [BabyProfile(createdAtUtc: t0, updatedAtUtc: t0)],
            events: [orphanEvent],
            careItems: [],
            careEntries: [],
            preferences: UserPreferences()
        )
        let badPreview = DecodedBackupPreview(payload: badPayload, wasEncrypted: false, babyCount: 1, eventCount: 1, careItemCount: 0, careEntryCount: 0)
        await #expect(throws: Error.self) {
            _ = try await JSONBackupCodec.applyRestore(badPreview, mode: .replaceAll, to: store)
        }
        // Existing local event must still be intact after rollback!
        #expect(try await store.fetchEvent(id: sharedId) != nil)
    }

    @Test("LegacyWebImporter imports v1 payload, skips sample/demo logs, dedupes vitamin_d, and is idempotent")
    func legacyWebImporterFlowAndDedupe() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0 + 3600)
        let jsonString = """
        {
          "app": "mali-ritam",
          "version": 1,
          "exportedAt": "2026-11-20T12:00:00Z",
          "profile": {
            "name": "Sunce",
            "birthDate": "2026-10-10",
            "feedingMode": "combo",
            "volumeUnit": "ml",
            "isSampleData": false
          },
          "logs": [
            { "id": "demo_1", "kind": "diaper", "time": \(baseMs), "diaperType": "wet", "isSample": true },
            { "id": "log_sleep_1", "kind": "sleep", "startTime": \(baseMs - 3600000), "endTime": \(baseMs), "tags": ["crib", "active_twitchy"], "note": "Mirno" },
            { "id": "log_feed_1", "kind": "feed", "startTime": \(baseMs + 60000), "feedType": "breast", "lastSide": "left", "leftDurationSec": 300, "rightDurationSec": 240 },
            { "id": "log_diaper_1", "kind": "diaper", "time": \(baseMs + 120000), "diaperType": "dirty", "stoolNote": "mustard" },
            { "id": "log_tummy_1", "kind": "care", "time": \(baseMs + 180000), "careType": "tummy_time", "durationMin": 5 },
            { "id": "log_vitd_deleted", "kind": "care", "time": \(baseMs + 200000), "careType": "vitamin_d" },
            { "id": "log_vitd_already", "kind": "care", "time": \(baseMs + 240000), "careType": "vitamin_d" },
            { "id": "log_vitd_new", "kind": "care", "time": \(baseMs + 300000), "careType": "vitamin_d" }
          ],
          "careTherapy": {
            "items": [
              { "id": "care_item_vitamin_d", "name": "Vitamin D", "category": "dodatak_ishrani", "actionVerb": "davanje", "pinned": true, "archived": false, "templateKey": "vitamin_d", "createdAt": \(baseMs), "updatedAt": \(baseMs) }
            ],
            "entries": [
              { "id": "ce_1", "itemId": "care_item_vitamin_d", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs + 240000), "createdAt": \(baseMs + 240000), "updatedAt": \(baseMs + 240000), "idempotencyKey": "legacy_vitd_log_vitd_already", "legacyLogId": "log_vitd_already" }
            ],
            "deletedLegacyLogIds": ["log_vitd_deleted"]
          }
        }
        """

        let data = Data(jsonString.utf8)
        let store = try SQLiteEventStore(inMemory: true)
        let options = LegacyWebImportOptions(includeSampleData: false, importCareTherapy: true, importBabyProfile: true)

        let preview1 = try LegacyWebImporter.prepareImport(
            from: data,
            options: options,
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview1.sampleSkippedCount == 1)
        #expect(preview1.mappedEventCount == 4) // sleep, feed, diaper, tummy_time
        #expect(preview1.mappedCareEntryCount == 2) // ce_1 + log_vitd_new (deleted & already skipped)
        #expect(preview1.babyProfilePatch?.nickname == "Sunce")

        let commit1 = try await LegacyWebImporter.commitImport(preview1, into: store)
        #expect(commit1.insertedEvents == 4)
        #expect(commit1.insertedCareEntries == 2)

        // Second run with existing IDs -> 0 duplicates committed
        let existingIds = try await store.fetchExistingLegacySourceIds(babyId: BabyProfile.defaultBabyId)
        let existingCareItems = try await store.fetchCareItems(babyId: BabyProfile.defaultBabyId, includeArchived: true)
        let existingCareEntries = try await store.fetchCareEntries(babyId: BabyProfile.defaultBabyId, itemId: nil, from: nil, to: nil, includeDeleted: true)

        let preview2 = try LegacyWebImporter.prepareImport(
            from: data,
            options: options,
            existingLegacySourceIds: existingIds,
            existingCareItems: existingCareItems,
            existingCareEntries: existingCareEntries,
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview2.mappedEventCount == 0)
        #expect(preview2.mappedCareEntryCount == 0)
    }

    @Test("NaraHuckleberryCSVImporter auto-detects both formats, converts oz->ml, skips unsupported rows, and dedupes")
    func naraAndHuckleberryCSVImporter() async throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 18, minute: 0)

        let huckleberryCSV = """
        Type,Start,End,Duration,Start Condition,Start Location,End Condition,Notes
        Sleep,2026-11-21 09:00,2026-11-21 10:15,01:15,,,Crib,"Calm nap, crib"
        Feed,2026-11-21 11:00,,00:10,Formula,,4 oz,Bottle feed
        Diaper,2026-11-21 11:45,,,Wet and Dirty,,,
        Medication,2026-11-21 12:00,,,Drops,,,Skip clinical row
        """

        let naraCSV = """
        Type,Start Time,End Time,Feed Type,Diaper Type,Side,Left Duration,Right Duration,Amount,Unit,Notes
        Sleep,2026-11-21 13:00,2026-11-21 14:00,,,,,,,,Afternoon nap
        Feed,2026-11-21 14:30,,Breast,,Both,06:00,05:00,,,Nursing
        Diaper,2026-11-21 15:00,,,Wet,,,,,,
        Growth,2026-11-21 15:30,,,,,,,,,Skip growth
        """

        let store = try SQLiteEventStore(inMemory: true)

        let huckPreview = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(huckleberryCSV.utf8),
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(huckPreview.detectedSource == .huckleberry)
        #expect(huckPreview.mappedCount == 3)
        #expect(huckPreview.skippedUnsupportedCount == 1)
        let bottleEvent = huckPreview.mappedEvents.first { $0.kind == .feed }
        if case let .feed(details) = bottleEvent?.payload {
            #expect(details.method == .bottle)
            #expect(details.bottleContent == .formula)
            #expect(details.volumeMl == 118) // 4 oz -> 118 ml
        } else {
            Issue.record("Expected bottle feed")
        }

        let huckCommit1 = try await NaraHuckleberryCSVImporter.commitImport(huckPreview, into: store)
        #expect(huckCommit1.insertedEvents == 3)

        // Re-import dedupe check
        let existingIds = try await store.fetchExistingLegacySourceIds(babyId: BabyProfile.defaultBabyId)
        let huckPreview2 = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(huckleberryCSV.utf8),
            existingLegacySourceIds: existingIds,
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(huckPreview2.mappedCount == 0)
        #expect(huckPreview2.duplicateCount == 3)

        // Nara Baby import
        let naraPreview = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(naraCSV.utf8),
            existingLegacySourceIds: existingIds,
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(naraPreview.detectedSource == .naraBaby)
        #expect(naraPreview.mappedCount == 3)
        #expect(naraPreview.skippedUnsupportedCount == 1)
        let naraCommit = try await NaraHuckleberryCSVImporter.commitImport(naraPreview, into: store)
        #expect(naraCommit.insertedEvents == 3)
        #expect(try await store.fetchActiveEvents().count == 6)
    }

    @Test("NaraHuckleberryCSVImporter parses CRLF (\\r\\n) files with UTF-8 BOM, quoted CRLF newlines, Serbian diacritics, and dedupes")
    func naraAndHuckleberryCRLFImportAndDedupe() async throws {
        let now = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 18, minute: 0)

        let huckleberryCRLF = "\u{FEFF}" + [
            "Type,Start,End,Duration,Start Condition,Start Location,End Condition,Notes",
            "Sleep,2026-11-21 09:00,2026-11-21 10:15,01:15,,,Crib,\"Mirno spavanje,\r\nč ć š ž đ\"",
            "Feed,2026-11-21 11:00,,00:10,Formula,,4 oz,Flašica",
            "Diaper,2026-11-21 11:45,,,Wet and Dirty,,,",
            "Medication,2026-11-21 12:00,,,Drops,,,Preskoči"
        ].joined(separator: "\r\n") + "\r\n"

        let naraCRLF = "\u{FEFF}" + [
            "Type,Start Time,End Time,Feed Type,Diaper Type,Side,Left Duration,Right Duration,Amount,Unit,Notes",
            "Sleep,2026-11-21 13:00,2026-11-21 14:00,,,,,,,,\"Popodnevni san\r\nš đ\"",
            "Feed,2026-11-21 14:30,,Breast,,Both,06:00,05:00,,,Dojenje",
            "Diaper,2026-11-21 15:00,,,Wet,,,,,,",
            "Growth,2026-11-21 15:30,,,,,,,,,Preskoči"
        ].joined(separator: "\r\n") + "\r\n"

        let store = try SQLiteEventStore(inMemory: true)

        let huckPreview = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(huckleberryCRLF.utf8),
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(huckPreview.detectedSource == .huckleberry)
        #expect(huckPreview.mappedCount == 3)
        #expect(huckPreview.skippedUnsupportedCount == 1)
        let sleepEvent = huckPreview.mappedEvents.first { $0.kind == .sleep }
        if case let .sleep(details) = sleepEvent?.payload {
            #expect(details.note == "Mirno spavanje,\r\nč ć š ž đ")
        } else {
            Issue.record("Expected CRLF Huckleberry sleep event")
        }
        let huckCommit = try await NaraHuckleberryCSVImporter.commitImport(huckPreview, into: store)
        #expect(huckCommit.insertedEvents == 3)

        let existingAfterHuck = try await store.fetchExistingLegacySourceIds(babyId: BabyProfile.defaultBabyId)
        let huckReimport = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(huckleberryCRLF.utf8),
            existingLegacySourceIds: existingAfterHuck,
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(huckReimport.mappedCount == 0)
        #expect(huckReimport.duplicateCount == 3)

        let naraPreview = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(naraCRLF.utf8),
            existingLegacySourceIds: existingAfterHuck,
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(naraPreview.detectedSource == .naraBaby)
        #expect(naraPreview.mappedCount == 3)
        #expect(naraPreview.skippedUnsupportedCount == 1)
        let naraCommit = try await NaraHuckleberryCSVImporter.commitImport(naraPreview, into: store)
        #expect(naraCommit.insertedEvents == 3)

        let existingAfterNara = try await store.fetchExistingLegacySourceIds(babyId: BabyProfile.defaultBabyId)
        let naraReimport = try NaraHuckleberryCSVImporter.prepareImport(
            from: Data(naraCRLF.utf8),
            existingLegacySourceIds: existingAfterNara,
            defaultTimeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(naraReimport.mappedCount == 0)
        #expect(naraReimport.duplicateCount == 3)
    }

    @Test("LegacyWebImporter flags invalid careTherapy.entries via CareValidator")
    func legacyWebImporterValidatesCareEntries() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0)
        let futureMs = (now.timeIntervalSince1970 + 3600) * 1000.0 // > 300s skew

        let jsonString = """
        {
          "app": "mali-ritam",
          "version": 1,
          "logs": [],
          "careTherapy": {
            "items": [
              { "id": "ci_1", "name": "Vitamin D", "category": "dodatak_ishrani", "actionVerb": "davanje", "createdAt": \(baseMs), "updatedAt": \(baseMs) }
            ],
            "entries": [
              { "id": "ce_future", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(futureMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_future" }
            ],
            "deletedLegacyLogIds": []
          }
        }
        """

        let preview = try LegacyWebImporter.prepareImport(
            from: Data(jsonString.utf8),
            options: LegacyWebImportOptions(importCareTherapy: true),
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview.mappedCareEntryCount == 0)
        #expect(preview.invalidRowCount == 1)
        #expect(preview.invalidRowMessages.first?.contains("CareEntry ce_future") == true)

        let store = try SQLiteEventStore(inMemory: true)
        await #expect(throws: LegacyWebImportError.self) {
            _ = try await LegacyWebImporter.commitImport(preview, into: store, failOnInvalidRows: true)
        }
    }

    @Test("LegacyWebImporter rejects missing/orphaned itemId, empty snapshot/keys, and oversized itemNameSnapshot without mutating store")
    func legacyWebImporterRejectsInvalidCareEntryReferencesAndBlankFields() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0 + 60)
        let tooLongName = String(repeating: "a", count: CareValidator.maxItemNameLength + 1)

        let jsonString = """
        {
          "app": "mali-ritam",
          "version": 1,
          "logs": [],
          "careTherapy": {
            "items": [
              { "id": "ci_valid", "name": "Vitamin D", "category": "dodatak_ishrani", "actionVerb": "davanje", "createdAt": \(baseMs), "updatedAt": \(baseMs) }
            ],
            "entries": [
              { "id": "ce_missing_item", "itemId": "missing_item_id", "itemNameSnapshot": "Orphan", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_missing" },
              { "id": "ce_empty_itemid", "itemId": "   ", "itemNameSnapshot": "Orphan Drop", "categorySnapshot": "kapi", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_empty_itemid" },
              { "id": "ce_empty_name", "itemId": "ci_valid", "itemNameSnapshot": "   ", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_empty_name" },
              { "id": "ce_long_name", "itemId": "ci_valid", "itemNameSnapshot": "\(tooLongName)", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_long_name" },
              { "id": "   ", "itemId": "ci_valid", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_empty_id" },
              { "id": "ce_empty_key", "itemId": "ci_valid", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "  " }
            ],
            "deletedLegacyLogIds": []
          }
        }
        """

        let preview = try LegacyWebImporter.prepareImport(
            from: Data(jsonString.utf8),
            options: LegacyWebImportOptions(importCareTherapy: true),
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview.mappedCareEntryCount == 0)
        #expect(preview.mappedCareItems.count == 1) // Only ci_valid from items, no fallback items synthesized
        #expect(preview.invalidRowCount == 6)
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("ce_missing_item") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("ce_empty_itemid") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("ce_empty_name") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("ce_long_name") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("missing id") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("ce_empty_key") }))

        let store = try SQLiteEventStore(inMemory: true)
        await #expect(throws: LegacyWebImportError.self) {
            _ = try await LegacyWebImporter.commitImport(preview, into: store, failOnInvalidRows: true)
        }
        #expect(try await store.fetchCareItems(babyId: BabyProfile.defaultBabyId, includeArchived: true).isEmpty)
        #expect(try await store.fetchCareEntries(babyId: BabyProfile.defaultBabyId, includeDeleted: true).isEmpty)
    }

    @Test("Future exportedAt in LegacyWebImporter and JSONBackupCodec does not bypass +300s future-timestamp check")
    func futureExportedAtDoesNotBypassTimestampValidation() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0)
        let year2090Ms: Double = 3_786_912_000_000 // 2090-01-02T00:00:00Z
        let year2090Date = Date(timeIntervalSince1970: year2090Ms / 1000.0)
        let year2099Date = Date(timeIntervalSince1970: 4_070_908_800.0)

        let legacyJSON = """
        {
          "app": "mali-ritam",
          "version": 1,
          "exportedAt": "2099-01-01T00:00:00Z",
          "logs": [
            { "id": "log_2090", "kind": "diaper", "time": \(year2090Ms), "diaperType": "wet" }
          ],
          "careTherapy": {
            "items": [
              { "id": "ci_1", "name": "Vitamin D", "category": "dodatak_ishrani", "actionVerb": "davanje", "createdAt": \(baseMs), "updatedAt": \(baseMs) }
            ],
            "entries": [
              { "id": "ce_2090", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(year2090Ms), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "k_2090" }
            ],
            "deletedLegacyLogIds": []
          }
        }
        """

        let preview = try LegacyWebImporter.prepareImport(
            from: Data(legacyJSON.utf8),
            options: LegacyWebImportOptions(importCareTherapy: true),
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview.mappedEventCount == 0)
        #expect(preview.mappedCareEntryCount == 0)
        #expect(preview.invalidRowCount == 2)
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("CareEntry ce_2090") && $0.contains("futureTimestamp") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("Log log_2090") && $0.contains("futureTimestamp") }))

        let forgedBackup = LittleRhythmBackupV2(
            exportedAtUtc: year2099Date,
            babies: [BabyProfile(createdAtUtc: now, updatedAtUtc: now)],
            events: [SyntheticFixtures.makeEvent(occurredAtUtc: year2090Date, payload: .diaper(DiaperDetails(diaperType: .wet)))],
            careItems: [],
            careEntries: [],
            preferences: UserPreferences()
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let forgedData = try encoder.encode(forgedBackup)

        #expect(throws: JSONBackupError.self) {
            _ = try JSONBackupCodec.decodeAndValidate(forgedData, now: now, timeZone: SyntheticFixtures.belgradeTZ)
        }
    }

    @Test("LegacyWebImporter rejects empty/whitespace log.id and catches leading-whitespace demo_ sample logs")
    func legacyWebImporterTrimsLogIdsAndRejectsEmpty() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0 + 60)
        let json = """
        {
          "app": "mali-ritam",
          "version": 1,
          "logs": [
            { "id": "", "kind": "diaper", "time": \(baseMs), "diaperType": "wet" },
            { "id": "   ", "kind": "care", "time": \(baseMs), "careType": "vitamin_d" },
            { "id": " demo_1", "kind": "diaper", "time": \(baseMs), "diaperType": "wet" },
            { "id": "  log_valid  ", "kind": "diaper", "time": \(baseMs), "diaperType": "wet" }
          ],
          "careTherapy": { "items": [], "entries": [], "deletedLegacyLogIds": [] }
        }
        """

        let preview = try LegacyWebImporter.prepareImport(
            from: Data(json.utf8),
            options: LegacyWebImportOptions(includeSampleData: false, importCareTherapy: true),
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview.sampleSkippedCount == 1)
        #expect(preview.invalidRowCount == 2)
        #expect(preview.mappedCareEntryCount == 0)
        #expect(preview.mappedEventCount == 1)
        #expect(preview.mappedEvents.first?.legacySourceId == "web:log_valid")
    }

    @Test("LegacyWebImporter flags missing vitamin_d/tummy_time timestamps and invalid tummy_time durations instead of defaulting or clamping")
    func legacyWebImporterValidatesVitaminDAndTummyTime() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0 + 60)
        let json = """
        {
          "app": "mali-ritam",
          "version": 1,
          "logs": [
            { "id": "vitd_no_time", "kind": "care", "careType": "vitamin_d" },
            { "id": "tummy_no_time", "kind": "care", "careType": "tummy_time", "durationMin": 5 },
            { "id": "tummy_neg", "kind": "care", "time": \(baseMs), "careType": "tummy_time", "durationMin": -10 },
            { "id": "tummy_zero", "kind": "care", "time": \(baseMs), "careType": "tummy_time", "durationMin": 0 },
            { "id": "tummy_huge", "kind": "care", "time": \(baseMs), "careType": "tummy_time", "durationMin": 99999 },
            { "id": "tummy_default", "kind": "care", "time": \(baseMs), "careType": "tummy_time" }
          ],
          "careTherapy": { "items": [], "entries": [], "deletedLegacyLogIds": [] }
        }
        """

        let preview = try LegacyWebImporter.prepareImport(
            from: Data(json.utf8),
            options: LegacyWebImportOptions(importCareTherapy: true),
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview.mappedCareEntryCount == 0)
        #expect(preview.mappedEventCount == 1)
        #expect(preview.invalidRowCount == 5)
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("CareLog vitd_no_time") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("Log tummy_no_time") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("Log tummy_neg") && $0.contains("invalidTummyTimeDurationMinutes") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("Log tummy_zero") && $0.contains("invalidTummyTimeDurationMinutes") }))
        #expect(preview.invalidRowMessages.contains(where: { $0.contains("Log tummy_huge") && $0.contains("invalidTummyTimeDurationMinutes") }))

        if case let .tummyTime(details) = preview.mappedEvents.first?.payload {
            #expect(details.durationMinutes == 3)
        } else {
            Issue.record("Expected defaulted tummy_time event with durationMinutes == 3")
        }
    }

    @Test("LegacyWebImporter deduplicates duplicate careTherapy.entries[].id with distinct idempotencyKey and avoids SHA-256 UUID collisions")
    func legacyWebImporterDeduplicatesCareEntryIdAndUsesSHA256UUIDs() async throws {
        let baseMs: Double = 1_795_200_000_000
        let now = Date(timeIntervalSince1970: baseMs / 1000.0 + 60)
        let json = """
        {
          "app": "mali-ritam",
          "version": 1,
          "logs": [
            { "id": "log_A_01234567890123B", "kind": "diaper", "time": \(baseMs), "diaperType": "wet" },
            { "id": "log_B_01234567890123A", "kind": "diaper", "time": \(baseMs + 60000), "diaperType": "dirty" }
          ],
          "careTherapy": {
            "items": [
              { "id": "ci_1", "name": "Vitamin D", "category": "dodatak_ishrani", "actionVerb": "davanje", "createdAt": \(baseMs), "updatedAt": \(baseMs) }
            ],
            "entries": [
              { "id": "ce_dup", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "key_1" },
              { "id": "ce_dup", "itemId": "ci_1", "itemNameSnapshot": "Vitamin D", "categorySnapshot": "dodatak_ishrani", "actionVerb": "davanje", "recordedAt": \(baseMs + 60000), "createdAt": \(baseMs), "updatedAt": \(baseMs), "idempotencyKey": "key_2" }
            ],
            "deletedLegacyLogIds": []
          }
        }
        """

        let preview = try LegacyWebImporter.prepareImport(
            from: Data(json.utf8),
            options: LegacyWebImportOptions(importCareTherapy: true),
            timeZone: SyntheticFixtures.belgradeTZ,
            now: now
        )
        #expect(preview.invalidRowCount == 0)
        #expect(preview.mappedEventCount == 2)
        #expect(preview.mappedEvents[0].id != preview.mappedEvents[1].id)
        #expect(preview.mappedCareEntryCount == 1)
        #expect(preview.duplicateCount == 1)

        let store = try SQLiteEventStore(inMemory: true)
        let commit = try await LegacyWebImporter.commitImport(preview, into: store, failOnInvalidRows: true)
        #expect(commit.insertedEvents == 2)
        #expect(commit.insertedCareEntries == 1)
        #expect(commit.duplicateCareEntries == 0)
    }

    @Test("JSONBackupCodec.decodeAndValidate sanitizes BabyProfile, rejects blank/oversized CareEntry fields, and checks intra-backup referential integrity")
    func jsonBackupCodecValidationCompleteness() async throws {
        let t0 = SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 21, hour: 12, minute: 0)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601

        let baby = BabyProfile(
            nickname: "  Zvezda  ",
            birthDateIso: "   ",
            createdAtUtc: t0,
            updatedAtUtc: t0
        )
        let careItem = CareItem(name: "Vitamin D", category: .supplement, actionVerb: .giving, createdAtUtc: t0, updatedAtUtc: t0)
        let validEntry = CareEntry(
            babyId: baby.id,
            itemId: careItem.id,
            itemNameSnapshot: "Vitamin D",
            categorySnapshot: .supplement,
            actionVerb: .giving,
            recordedAtUtc: t0,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            idempotencyKey: "k_valid",
            createdAtUtc: t0,
            updatedAtUtc: t0
        )

        // 1. Sanitized BabyProfile is preserved in preview
        let cleanPayload = LittleRhythmBackupV2(
            exportedAtUtc: t0,
            babies: [baby],
            events: [],
            careItems: [careItem],
            careEntries: [validEntry],
            preferences: UserPreferences()
        )
        let cleanPreview = try JSONBackupCodec.decodeAndValidate(
            try encoder.encode(cleanPayload),
            now: t0,
            timeZone: SyntheticFixtures.belgradeTZ
        )
        #expect(cleanPreview.payload.babies.first?.nickname == "Zvezda")
        #expect(cleanPreview.payload.babies.first?.birthDateIso == nil)

        // 2. Rejects blank itemNameSnapshot, >60-char itemNameSnapshot, and blank idempotencyKey
        let tooLongName = String(repeating: "x", count: CareValidator.maxItemNameLength + 1)
        let badEntries: [CareEntry] = [
            CareEntry(
                babyId: baby.id,
                itemId: careItem.id,
                itemNameSnapshot: "   ",
                actionVerb: .giving,
                recordedAtUtc: t0,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                enteredUtcOffsetSeconds: 3600,
                idempotencyKey: "k1",
                createdAtUtc: t0,
                updatedAtUtc: t0
            ),
            CareEntry(
                babyId: baby.id,
                itemId: careItem.id,
                itemNameSnapshot: tooLongName,
                actionVerb: .giving,
                recordedAtUtc: t0,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                enteredUtcOffsetSeconds: 3600,
                idempotencyKey: "k2",
                createdAtUtc: t0,
                updatedAtUtc: t0
            ),
            CareEntry(
                babyId: baby.id,
                itemId: careItem.id,
                itemNameSnapshot: "Vitamin D",
                actionVerb: .giving,
                recordedAtUtc: t0,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                enteredUtcOffsetSeconds: 3600,
                idempotencyKey: "  ",
                createdAtUtc: t0,
                updatedAtUtc: t0
            )
        ]

        for badEntry in badEntries {
            let badPayload = LittleRhythmBackupV2(
                exportedAtUtc: t0,
                babies: [baby],
                events: [],
                careItems: [careItem],
                careEntries: [badEntry],
                preferences: UserPreferences()
            )
            let data = try encoder.encode(badPayload)
            #expect(throws: JSONBackupError.self) {
                _ = try JSONBackupCodec.decodeAndValidate(data, now: t0, timeZone: SyntheticFixtures.belgradeTZ)
            }
        }

        // 3. Rejects orphan babyId / itemId in default and .replaceAll mode, while allowing .merge when parent exists in store
        let orphanItemEntry = CareEntry(
            babyId: baby.id,
            itemId: UUID(),
            itemNameSnapshot: "Vitamin D",
            actionVerb: .giving,
            recordedAtUtc: t0,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            idempotencyKey: "k_orphan_item",
            createdAtUtc: t0,
            updatedAtUtc: t0
        )
        let orphanItemPayload = LittleRhythmBackupV2(
            exportedAtUtc: t0,
            babies: [baby],
            events: [],
            careItems: [],
            careEntries: [orphanItemEntry],
            preferences: UserPreferences()
        )
        let orphanItemData = try encoder.encode(orphanItemPayload)
        #expect(throws: JSONBackupError.self) {
            _ = try JSONBackupCodec.decodeAndValidate(orphanItemData, mode: .replaceAll, now: t0, timeZone: SyntheticFixtures.belgradeTZ)
        }

        let orphanBabyPayload = LittleRhythmBackupV2(
            exportedAtUtc: t0,
            babies: [baby],
            events: [BabyEvent(
                babyId: UUID(),
                occurredAtUtc: t0,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                enteredUtcOffsetSeconds: 3600,
                payload: .diaper(DiaperDetails(diaperType: .wet)),
                createdAtUtc: t0,
                updatedAtUtc: t0
            )],
            careItems: [],
            careEntries: [],
            preferences: UserPreferences()
        )
        #expect(throws: JSONBackupError.self) {
            _ = try JSONBackupCodec.decodeAndValidate(try encoder.encode(orphanBabyPayload), now: t0, timeZone: SyntheticFixtures.belgradeTZ)
        }

        // Partial merge backup referencing an existing CareItem in the store succeeds in .merge mode
        let store = try SQLiteEventStore(inMemory: true)
        _ = try await store.saveCareItem(careItem)
        let partialMergePayload = LittleRhythmBackupV2(
            exportedAtUtc: t0,
            babies: [],
            events: [],
            careItems: [],
            careEntries: [validEntry],
            preferences: UserPreferences()
        )
        let mergePreview = try JSONBackupCodec.decodeAndValidate(
            try encoder.encode(partialMergePayload),
            mode: .merge,
            now: t0,
            timeZone: SyntheticFixtures.belgradeTZ
        )
        let mergeResult = try await JSONBackupCodec.applyRestore(mergePreview, mode: .merge, to: store)
        #expect(mergeResult.restoredCareEntries == 1)
    }
}
#endif

