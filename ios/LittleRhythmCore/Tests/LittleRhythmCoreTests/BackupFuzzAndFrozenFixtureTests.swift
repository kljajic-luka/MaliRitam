#if canImport(CryptoKit)
import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Golden Backup Compatibility, Fuzz Corruption & Import Size Bounds")
struct BackupFuzzAndFrozenFixtureTests {
    private var referenceNow: Date {
        SyntheticFixtures.date(in: SyntheticFixtures.belgradeTZ, year: 2026, month: 11, day: 23, hour: 10)
    }

    @Test("Frozen v2 plaintext backup decodes backwards-compatibly and restores intact")
    func frozenV2PlaintextDecodesAndRestores() async throws {
        let data = try #require(Data(base64Encoded: FrozenV2BackupFixture.plaintextBase64))
        let preview = try JSONBackupCodec.decodeAndValidate(data, now: referenceNow)

        #expect(preview.wasEncrypted == false)
        #expect(preview.babyCount == 1)
        #expect(preview.eventCount == 1)
        #expect(preview.careItemCount == 1)
        #expect(preview.careEntryCount == 1)
        #expect(preview.payload.preferences.lastBackupExportedAtUtc == nil)
        #expect(preview.payload.babies.first?.nickname == "Zvezda")

        let store = try SQLiteEventStore(inMemory: true)
        let restored = try await JSONBackupCodec.applyRestore(preview, mode: .replaceAll, to: store)
        #expect(restored.restoredEvents == 1)
        #expect(try await store.fetchEvent(id: FrozenV2BackupFixture.exportedEventId) != nil)
        let items = try await store.fetchCareItems(babyId: FrozenV2BackupFixture.exportedBabyId, includeArchived: true)
        #expect(items.map(\.id) == [FrozenV2BackupFixture.exportedCareItemId])
    }

    @Test("Frozen v2 AES-GCM envelope (independently encrypted at 600k PBKDF2) decrypts and validates")
    func frozenV2EncryptedCrossImplDecrypts() throws {
        let encryptedData = Data(FrozenV2BackupFixture.encryptedEnvelopeJSON.utf8)
        #expect(BackupCrypto.isEncryptedBackup(encryptedData))

        let preview = try JSONBackupCodec.decodeAndValidate(
            encryptedData,
            passphrase: FrozenV2BackupFixture.passphrase,
            now: referenceNow
        )
        #expect(preview.wasEncrypted == true)
        #expect(preview.eventCount == 1)
        #expect(preview.careEntryCount == 1)
        #expect(preview.payload.events.first?.id == FrozenV2BackupFixture.exportedEventId)
        #expect(preview.payload.careEntries.first?.id == FrozenV2BackupFixture.exportedCareEntryId)
    }

    @Test("Truncated, bit-flipped, and garbage backup inputs fail cleanly without trapping")
    func corruptedAndTruncatedInputsRejected() throws {
        let validEncrypted = Data(FrozenV2BackupFixture.encryptedEnvelopeJSON.utf8)
        let validEnvelope = try JSONDecoder().decode(EncryptedBackupEnvelope.self, from: validEncrypted)

        let badPlainInputs: [Data] = [
            Data(),
            Data("{".utf8),
            Data("{\"app\":\"little-rhythm-ios\"}".utf8),
            Data([0xFF, 0x00, 0xFE, 0x01, 0xAA, 0xBB]),
            validEncrypted.prefix(validEncrypted.count / 2),
        ]
        for sample in badPlainInputs {
            #expect(throws: Error.self) {
                _ = try JSONBackupCodec.decodeAndValidate(
                    sample,
                    passphrase: FrozenV2BackupFixture.passphrase,
                    now: referenceNow
                )
            }
        }

        // Flip a single byte in ciphertext and confirm GCM authentication fails.
        var flippedCiphertext = try #require(Data(base64Encoded: validEnvelope.ciphertextB64))
        flippedCiphertext[0] ^= 0x01
        let tamperedCipherEnvelope = EncryptedBackupEnvelope(
            format: validEnvelope.format,
            version: validEnvelope.version,
            kdf: validEnvelope.kdf,
            iterations: validEnvelope.iterations,
            saltB64: validEnvelope.saltB64,
            nonceB64: validEnvelope.nonceB64,
            ciphertextB64: flippedCiphertext.base64EncodedString(),
            tagB64: validEnvelope.tagB64
        )
        let tamperedData = try JSONEncoder().encode(tamperedCipherEnvelope)
        #expect(throws: BackupCryptoError.authenticationFailed) {
            _ = try BackupCrypto.decrypt(encryptedData: tamperedData, passphrase: FrozenV2BackupFixture.passphrase)
        }
    }

    @Test("All backup and external importers reject oversized (>25 MB) payloads before parsing or KDF")
    func oversizedPayloadsRejectedImmediately() {
        let oversized = Data(repeating: 0x20, count: BackupCrypto.maxInputBytes + 1)

        #expect(!BackupCrypto.isEncryptedBackup(oversized))
        #expect(throws: BackupCryptoError.payloadTooLarge(maxBytes: BackupCrypto.maxInputBytes)) {
            _ = try BackupCrypto.decrypt(encryptedData: oversized, passphrase: FrozenV2BackupFixture.passphrase)
        }
        #expect(throws: JSONBackupError.payloadTooLarge(maxBytes: JSONBackupCodec.maxImportBytes)) {
            _ = try JSONBackupCodec.decodeAndValidate(oversized, now: referenceNow)
        }
        #expect(throws: LegacyWebImportError.payloadTooLarge(maxBytes: LegacyWebImporter.maxImportBytes)) {
            _ = try LegacyWebImporter.prepareImport(from: oversized, now: referenceNow)
        }
        #expect(throws: ExternalCSVImportError.payloadTooLarge(maxBytes: NaraHuckleberryCSVImporter.maxImportBytes)) {
            _ = try NaraHuckleberryCSVImporter.prepareImport(from: oversized, now: referenceNow)
        }
    }
}
#endif
