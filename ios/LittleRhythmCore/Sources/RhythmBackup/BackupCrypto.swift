import CommonCrypto
import CryptoKit
import Foundation
import Security

public enum BackupCryptoError: Error, Equatable, Sendable {
    case emptyPassphrase
    case passphraseTooShort(minLength: Int)
    case payloadTooLarge(maxBytes: Int)
    case invalidEnvelope(String)
    case keyDerivationFailed
    case authenticationFailed
    case encodingFailed
}

public struct EncryptedBackupEnvelope: Codable, Equatable, Sendable {
    public let format: String
    public let version: Int
    public let kdf: String
    public let iterations: Int
    public let saltB64: String
    public let nonceB64: String
    public let ciphertextB64: String
    public let tagB64: String

    public init(
        format: String = BackupCrypto.formatIdentifier,
        version: Int = BackupCrypto.envelopeVersion,
        kdf: String = BackupCrypto.kdfIdentifier,
        iterations: Int = BackupCrypto.pbkdf2Iterations,
        saltB64: String,
        nonceB64: String,
        ciphertextB64: String,
        tagB64: String
    ) {
        self.format = format
        self.version = version
        self.kdf = kdf
        self.iterations = iterations
        self.saltB64 = saltB64
        self.nonceB64 = nonceB64
        self.ciphertextB64 = ciphertextB64
        self.tagB64 = tagB64
    }

    var authenticatingData: Data {
        let aad = "\(format)|v\(version)|\(kdf)|\(iterations)|\(saltB64)|\(nonceB64)"
        return Data(aad.utf8)
    }
}

/// Zero-dependency CryptoKit AES-GCM + CommonCrypto PBKDF2-HMAC-SHA256 backup encryption.
public enum BackupCrypto {
    public static let formatIdentifier = "little-rhythm-encrypted-backup"
    public static let envelopeVersion = 1
    public static let kdfIdentifier = "pbkdf2-sha256"
    public static let pbkdf2Iterations = 600_000
    public static let maxPbkdf2Iterations = 5_000_000
    public static let maxInputBytes = 25 * 1024 * 1024
    public static let minPassphraseLength = 6
    public static let saltByteCount = 32
    public static let nonceByteCount = 12
    public static let tagByteCount = 16

    public static func isEncryptedBackup(_ data: Data) -> Bool {
        guard data.count <= maxInputBytes else {
            return false
        }
        guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
            let format = obj["format"] as? String
        else {
            return false
        }
        return format == formatIdentifier
    }

    public static func encrypt(plaintext: Data, passphrase: String) throws -> Data {
        let normalizedPass = try validatePassphrase(passphrase)

        var salt = [UInt8](repeating: 0, count: saltByteCount)
        let saltStatus = SecRandomCopyBytes(kSecRandomDefault, saltByteCount, &salt)
        guard saltStatus == errSecSuccess else {
            throw BackupCryptoError.keyDerivationFailed
        }
        let saltData = Data(salt)

        var nonceBytes = [UInt8](repeating: 0, count: nonceByteCount)
        let nonceStatus = SecRandomCopyBytes(kSecRandomDefault, nonceByteCount, &nonceBytes)
        guard nonceStatus == errSecSuccess else {
            throw BackupCryptoError.keyDerivationFailed
        }
        let nonce = try AES.GCM.Nonce(data: Data(nonceBytes))

        let saltB64 = saltData.base64EncodedString()
        let nonceB64 = Data(nonce).base64EncodedString()
        let aadParts = [
            formatIdentifier, "v\(envelopeVersion)", kdfIdentifier, "\(pbkdf2Iterations)", saltB64, nonceB64,
        ]
        let aadString = aadParts.joined(separator: "|")
        let aadData = Data(aadString.utf8)

        let key = try deriveKey(passphrase: normalizedPass, salt: saltData, iterations: pbkdf2Iterations)
        let sealed = try AES.GCM.seal(plaintext, using: key, nonce: nonce, authenticating: aadData)

        let envelope = EncryptedBackupEnvelope(
            format: formatIdentifier,
            version: envelopeVersion,
            kdf: kdfIdentifier,
            iterations: pbkdf2Iterations,
            saltB64: saltB64,
            nonceB64: nonceB64,
            ciphertextB64: sealed.ciphertext.base64EncodedString(),
            tagB64: sealed.tag.base64EncodedString()
        )

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(envelope)
    }

    public static func decrypt(encryptedData: Data, passphrase: String) throws -> Data {
        guard encryptedData.count <= maxInputBytes else {
            throw BackupCryptoError.payloadTooLarge(maxBytes: maxInputBytes)
        }
        let normalizedPass = try validatePassphrase(passphrase)

        let envelope: EncryptedBackupEnvelope
        do {
            envelope = try JSONDecoder().decode(EncryptedBackupEnvelope.self, from: encryptedData)
        } catch {
            throw BackupCryptoError.invalidEnvelope("Malformed encrypted envelope")
        }

        guard envelope.format == formatIdentifier,
            envelope.version == envelopeVersion,
            envelope.kdf == kdfIdentifier,
            envelope.iterations >= pbkdf2Iterations,
            envelope.iterations <= maxPbkdf2Iterations,
            let validIterations = UInt32(exactly: envelope.iterations),
            let saltData = Data(base64Encoded: envelope.saltB64),
            saltData.count == saltByteCount,
            let nonceData = Data(base64Encoded: envelope.nonceB64),
            nonceData.count == nonceByteCount,
            let ciphertextData = Data(base64Encoded: envelope.ciphertextB64),
            let tagData = Data(base64Encoded: envelope.tagB64),
            tagData.count == tagByteCount
        else {
            throw BackupCryptoError.invalidEnvelope("Unsupported or corrupted envelope parameters")
        }

        let key = try deriveKey(passphrase: normalizedPass, salt: saltData, iterations: Int(validIterations))
        do {
            let nonce = try AES.GCM.Nonce(data: nonceData)
            let sealedBox = try AES.GCM.SealedBox(nonce: nonce, ciphertext: ciphertextData, tag: tagData)
            return try AES.GCM.open(sealedBox, using: key, authenticating: envelope.authenticatingData)
        } catch {
            throw BackupCryptoError.authenticationFailed
        }
    }

    private static func validatePassphrase(_ raw: String) throws -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw BackupCryptoError.emptyPassphrase
        }
        guard trimmed.count >= minPassphraseLength else {
            throw BackupCryptoError.passphraseTooShort(minLength: minPassphraseLength)
        }
        return trimmed
    }

    private static func deriveKey(passphrase: String, salt: Data, iterations: Int) throws -> SymmetricKey {
        guard iterations >= pbkdf2Iterations,
            iterations <= maxPbkdf2Iterations,
            let validIterations = UInt32(exactly: iterations)
        else {
            throw BackupCryptoError.invalidEnvelope("Unsupported KDF iteration count")
        }

        let passwordData = Array(passphrase.utf8)
        let saltBytes = [UInt8](salt)
        var derivedBytes = [UInt8](repeating: 0, count: 32)
        defer {
            for idx in derivedBytes.indices {
                derivedBytes[idx] = 0
            }
        }

        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2),
            passphrase,
            passwordData.count,
            saltBytes,
            saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),
            validIterations,
            &derivedBytes,
            derivedBytes.count
        )

        guard status == CCCryptorStatus(kCCSuccess) else {
            throw BackupCryptoError.keyDerivationFailed
        }
        return SymmetricKey(data: derivedBytes)
    }
}
