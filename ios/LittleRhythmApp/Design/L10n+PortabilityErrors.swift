import Foundation
import LittleRhythmCore

extension L10n {
    private func payloadTooLargeMessage(maxBytes: Int) -> String {
        let maxMegabytes = max(1, maxBytes / (1024 * 1024))
        return pick(
            "Datoteka je prevelika za uvoz (najviše \(maxMegabytes) MB).",
            "The selected file is too large to import (maximum \(maxMegabytes) MB)."
        )
    }

    func backupErrorMessage(_ backupError: JSONBackupError) -> String {
        switch backupError {
        case .passphraseRequired:
            return pick(
                "Ova rezervna kopija je šifrovana. Unesi lozinku za otključavanje.",
                "This backup is encrypted. Enter the passphrase to unlock."
            )
        case .payloadTooLarge(let maxBytes):
            return payloadTooLargeMessage(maxBytes: maxBytes)
        case .unsupportedApp:
            return pick(
                "Izabrana datoteka nije rezervna kopija aplikacije Mali Ritam.",
                "Selected file is not a Little Rhythm backup."
            )
        case .unsupportedSchemaVersion(let version):
            return pick(
                "Verzija rezervne kopije (\(version)) nije podržana.",
                "Backup version (\(version)) is not supported."
            )
        case .invalidPayload:
            return pick(
                "Datoteka rezervne kopije nije ispravna ili je oštećena.",
                "The backup file is invalid or corrupted."
            )
        case .validationFailed:
            return pick(
                "Podaci u rezervnoj kopiji nisu prošli proveru ispravnosti.",
                "Backup records failed structural validation."
            )
        }
    }

    func cryptoErrorMessage(_ cryptoError: BackupCryptoError) -> String {
        switch cryptoError {
        case .emptyPassphrase:
            return pick(
                "Unesi lozinku od najmanje 6 znakova.",
                "Enter a passphrase of at least 6 characters."
            )
        case .passphraseTooShort(let min):
            return pick(
                "Lozinka mora imati najmanje \(min) znakova.",
                "Passphrase must be at least \(min) characters."
            )
        case .payloadTooLarge(let maxBytes):
            return payloadTooLargeMessage(maxBytes: maxBytes)
        case .invalidEnvelope:
            return pick(
                "Šifrovana rezervna kopija nije u prepoznatom formatu.",
                "Encrypted backup format could not be recognized."
            )
        case .keyDerivationFailed:
            return pick(
                "Nije uspela priprema ključa za šifrovanje.",
                "Could not derive encryption key."
            )
        case .authenticationFailed:
            return pick(
                "Lozinka nije tačna ili je datoteka izmenjena.",
                "Incorrect passphrase or modified backup file."
            )
        case .encodingFailed:
            return pick(
                "Nije uspelo šifrovanje rezervne kopije.",
                "Could not encrypt the backup."
            )
        }
    }

    func legacyWebImportErrorMessage(_ webError: LegacyWebImportError) -> String {
        switch webError {
        case .payloadTooLarge(let maxBytes):
            return payloadTooLargeMessage(maxBytes: maxBytes)
        case .invalidJSON:
            return pick(
                "JSON datoteka iz veb aplikacije nije ispravnog formata.",
                "The web app JSON file is not valid."
            )
        case .unsupportedApp:
            return pick(
                "Izabrana JSON datoteka nije izvoz Mali Ritam veb aplikacije.",
                "Selected JSON file is not a Mali Ritam web export."
            )
        case .unsupportedVersion(let version):
            return pick(
                "Verzija veb izvoza (\(version)) nije podržana.",
                "Web export version (\(version)) is not supported."
            )
        case .invalidRows:
            return pick(
                "Pojedini redovi u datoteci nisu mogli da se učitaju.",
                "Some rows in the file could not be imported."
            )
        }
    }

    func externalCSVImportErrorMessage(_ csvError: ExternalCSVImportError) -> String {
        switch csvError {
        case .payloadTooLarge(let maxBytes):
            return payloadTooLargeMessage(maxBytes: maxBytes)
        case .emptyInput:
            return pick("CSV datoteka je prazna.", "The CSV file is empty.")
        case .malformedCSV:
            return pick(
                "CSV datoteka nije ispravnog formata.",
                "The CSV file could not be parsed."
            )
        case .unrecognizedFormat:
            return pick(
                "CSV zaglavlje ne odgovara Nara Baby ili Huckleberry izvozu.",
                "CSV headers do not match Nara Baby or Huckleberry exports."
            )
        }
    }

    func storageErrorMessage(_ storageError: StorageError) -> String? {
        switch storageError {
        case .activeSleepAlreadyRunning:
            return pick("Tajmer spavanja je već uključen.", "A sleep timer is already running.")
        case .noActiveSleepDraft:
            return pick("Nema aktivnog tajmera spavanja.", "No sleep timer is currently running.")
        case .activeFeedAlreadyRunning:
            return pick("Tajmer dojenja je već uključen.", "A nursing timer is already running.")
        case .noActiveFeedDraft:
            return pick("Nema aktivnog tajmera dojenja.", "No nursing timer is currently running.")
        case .babyNotFound:
            return pick("Profil bebe nije pronađen.", "Baby profile could not be found.")
        case .careItemNotFound:
            return pick("Stavka nege nije pronađena.", "Care item could not be found.")
        case .careEntryNotFound:
            return pick("Zapis nege nije pronađen.", "Care entry could not be found.")
        case .duplicateCareIdempotencyKey:
            return pick("Isti unos nege je već sačuvan.", "This care entry was already saved.")
        default:
            return nil
        }
    }
}
