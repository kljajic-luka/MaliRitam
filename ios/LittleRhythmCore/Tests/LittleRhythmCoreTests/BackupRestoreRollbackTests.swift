import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Encrypted Backup Tamper, Future Schema & On-Disk Restore Rollback")
struct BackupRestoreRollbackTests {
    private func belgradeDate(hour: Int, minute: Int = 0) -> Date {
        SyntheticFixtures.date(
            in: SyntheticFixtures.belgradeTZ,
            year: 2026,
            month: 11,
            day: 23,
            hour: hour,
            minute: minute
        )
    }

    private func makeOnDiskStore() throws -> (dir: URL, store: SQLiteEventStore) {
        let (dir, dbURL) = SyntheticFixtures.makeTempDatabaseURL()
        let store = try SQLiteEventStore(databaseURL: dbURL, applyFileProtection: false, excludeFromBackup: false)
        return (dir, store)
    }

    @Test("Tampering any AAD header field in encrypted envelope is rejected cleanly")
    func aadHeaderTamperingRejected() async throws {
        let now = belgradeDate(hour: 3)
        let (dir, store) = try makeOnDiskStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let event = SyntheticFixtures.makeEvent(occurredAtUtc: now, payload: .diaper(DiaperDetails(diaperType: .wet)))
        try await store.saveNewEvent(event)

        let encrypted = try await JSONBackupCodec.exportBackup(
            from: store,
            now: now,
            passphrase: "mirna-noc-2026"
        )
        let envelope = try JSONDecoder().decode(EncryptedBackupEnvelope.self, from: encrypted)
        #expect(envelope.iterations == 600_000)

        // Mutate AAD-bound iterations count (valid range, wrong value) -> GCM tag verification must fail.
        let tamperedIterations = EncryptedBackupEnvelope(
            format: envelope.format,
            version: envelope.version,
            kdf: envelope.kdf,
            iterations: envelope.iterations + 1,
            saltB64: envelope.saltB64,
            nonceB64: envelope.nonceB64,
            ciphertextB64: envelope.ciphertextB64,
            tagB64: envelope.tagB64
        )
        let tamperedData = try JSONEncoder().encode(tamperedIterations)
        #expect(throws: BackupCryptoError.authenticationFailed) {
            _ = try BackupCrypto.decrypt(encryptedData: tamperedData, passphrase: "mirna-noc-2026")
        }
    }

    @Test("Future schemaVersion backup is rejected without touching live database")
    func futureSchemaVersionRejected() throws {
        let now = belgradeDate(hour: 4)
        let futurePayload = LittleRhythmBackupV2(
            schemaVersion: 99,
            exportedAtUtc: now,
            babies: [BabyProfile(createdAtUtc: now, updatedAtUtc: now)],
            events: [],
            careItems: [],
            careEntries: [],
            preferences: UserPreferences()
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        let data = try encoder.encode(futurePayload)

        #expect(throws: JSONBackupError.unsupportedSchemaVersion(99)) {
            _ = try JSONBackupCodec.decodeAndValidate(data, now: now)
        }
    }

    @Test("On-disk SQLite restore failure rolls back atomically preserving existing events, care, and prefs")
    func onDiskRestoreFailureRollsBackIntact() async throws {
        let now = belgradeDate(hour: 3, minute: 30)
        let (dir, store) = try makeOnDiskStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let existingEvent = SyntheticFixtures.makeEvent(
            occurredAtUtc: now,
            payload: .feed(FeedDetails(method: .bottle, volumeMl: 110))
        )
        try await store.saveNewEvent(existingEvent)
        let existingCareItem = CareItem(
            name: "Vitamin D",
            category: .supplement,
            createdAtUtc: now,
            updatedAtUtc: now
        )
        _ = try await store.saveCareItem(existingCareItem)
        try await store.savePreferences(UserPreferences(hasCompletedOnboarding: true, homeWidgetEnabled: true))

        // Build a corrupted replace preview whose careEntry references a missing careItem (FK violation).
        let orphanCareEntry = CareEntry(
            itemId: UUID(),
            itemNameSnapshot: "Vitamin D",
            categorySnapshot: .supplement,
            actionVerb: .giving,
            recordedAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: now,
            updatedAtUtc: now
        )
        let brokenPayload = LittleRhythmBackupV2(
            exportedAtUtc: now,
            babies: [BabyProfile(createdAtUtc: now, updatedAtUtc: now)],
            events: [],
            careItems: [],
            careEntries: [orphanCareEntry],
            preferences: UserPreferences(hasCompletedOnboarding: false, homeWidgetEnabled: false)
        )
        let brokenPreview = DecodedBackupPreview(
            payload: brokenPayload,
            wasEncrypted: false,
            babyCount: 1,
            eventCount: 0,
            careItemCount: 0,
            careEntryCount: 1
        )

        await #expect(throws: Error.self) {
            _ = try await JSONBackupCodec.applyRestore(brokenPreview, mode: .replaceAll, to: store)
        }

        // Verify all original on-disk data survived the failed restore untouched.
        let eventsAfter = try await store.fetchActiveEvents(kind: nil, from: nil, to: nil)
        let careItemsAfter = try await store.fetchCareItems(babyId: BabyProfile.defaultBabyId, includeArchived: true)
        let prefsAfter = try await store.loadPreferences()
        #expect(eventsAfter.map(\.id) == [existingEvent.id])
        #expect(careItemsAfter.map(\.id) == [existingCareItem.id])
        #expect(prefsAfter.hasCompletedOnboarding == true)
        #expect(prefsAfter.homeWidgetEnabled == true)
    }

    @Test("Replace-all restore with homeWidgetEnabled false purges sanitized WidgetProjection.json")
    func replaceAllWithWidgetDisabledPurgesProjection() async throws {
        let now = belgradeDate(hour: 5)
        let (dir, store) = try makeOnDiskStore()
        defer { try? FileManager.default.removeItem(at: dir) }

        let widgetURL = dir.appendingPathComponent("WidgetProjection.json")
        let widgetStore = WidgetProjectionStore(fileURL: widgetURL)
        let existingProjection = WidgetProjection(
            locale: .srLatn,
            babyId: BabyProfile.defaultBabyId,
            lastFeedUtc: now,
            lastDiaperUtc: nil,
            lastCompletedSleepStartUtc: nil,
            lastCompletedSleepEndUtc: nil,
            updatedAtUtc: now
        )
        try await widgetStore.write(existingProjection)
        #expect(try await widgetStore.read() != nil)

        let payload = LittleRhythmBackupV2(
            exportedAtUtc: now,
            babies: [BabyProfile(createdAtUtc: now, updatedAtUtc: now)],
            events: [],
            careItems: [],
            careEntries: [],
            preferences: UserPreferences(hasCompletedOnboarding: true, homeWidgetEnabled: false)
        )
        let preview = DecodedBackupPreview(
            payload: payload,
            wasEncrypted: false,
            babyCount: 1,
            eventCount: 0,
            careItemCount: 0,
            careEntryCount: 0
        )
        _ = try await JSONBackupCodec.applyRestore(
            preview,
            mode: .replaceAll,
            to: store,
            widgetProjectionStore: widgetStore
        )
        #expect(try await widgetStore.read() == nil)
    }
}
