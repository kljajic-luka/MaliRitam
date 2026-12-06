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
                "This file isn't a Little Rhythm backup."
            )
        case .unsupportedSchemaVersion(let version):
            return pick(
                "Verzija rezervne kopije (\(version)) nije podržana. Ažuriraj Mali Ritam u App Store-u.",
                "This app doesn't support backup version (\(version)). Update Mali Ritam in the App Store."
            )
        case .invalidPayload:
            return pick(
                "Datoteka rezervne kopije nije ispravna ili je oštećena.",
                "The backup file isn't valid or may be damaged."
            )
        case .validationFailed:
            return pick(
                "Podaci u rezervnoj kopiji nisu prošli proveru ispravnosti.",
                "The records in this backup couldn't be validated."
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
                "Couldn't recognize the encrypted backup format."
            )
        case .keyDerivationFailed:
            return pick(
                "Nije uspela priprema ključa za šifrovanje.",
                "Couldn't prepare the encryption key."
            )
        case .authenticationFailed:
            return pick(
                "Lozinka nije tačna ili je datoteka izmenjena.",
                "Incorrect passphrase or modified backup file."
            )
        case .encodingFailed:
            return pick(
                "Nije uspelo šifrovanje rezervne kopije.",
                "Couldn't encrypt the backup."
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
                "The web app JSON file isn't valid."
            )
        case .unsupportedApp:
            return pick(
                "Izabrana JSON datoteka nije izvoz Mali Ritam veb aplikacije.",
                "This JSON file isn't a Mali Ritam web export."
            )
        case .unsupportedVersion(let version):
            return pick(
                "Verzija veb izvoza (\(version)) nije podržana.",
                "This app doesn't support web export version (\(version))."
            )
        case .invalidRows:
            return pick(
                "Pojedini redovi u datoteci nisu mogli da se učitaju.",
                "Some rows in the file couldn't be imported."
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
                "Couldn't read the CSV file."
            )
        case .unrecognizedFormat:
            return pick(
                "CSV zaglavlje ne odgovara Nara Baby ili Huckleberry izvozu. Izvezi originalni CSV direktno iz te aplikacije.",
                "These CSV headers don't match a Nara Baby or Huckleberry export. Export the original CSV directly from that app."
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
            return pick("Profil bebe nije pronađen.", "Couldn't find the baby profile.")
        case .careItemNotFound:
            return pick("Stavka nege nije pronađena.", "Couldn't find the care item.")
        case .careEntryNotFound:
            return pick("Zapis nege nije pronađen.", "Couldn't find the care entry.")
        case .duplicateCareIdempotencyKey:
            return pick("Isti unos nege je već sačuvan.", "This care entry was already saved.")
        case .queryFailed(let detail), .openFailed(let detail):
            if isDiskFullDetail(detail) {
                return diskFullMessage
            }
            return nil
        case .migrationFailed(_, let detail):
            if isDiskFullDetail(detail) {
                return diskFullMessage
            }
            return nil
        default:
            return nil
        }
    }

    private func isDiskFullDetail(_ detail: String) -> Bool {
        detail.localizedCaseInsensitiveContains("full")
            || detail.localizedCaseInsensitiveContains("SQLITE_FULL")
            || detail.localizedCaseInsensitiveContains("code=13")
    }

    private var diskFullMessage: String {
        pick(
            "Memorija telefona je puna. Oslobodi malo prostora u Podešavanjima iPhone-a da bi se zapisi sačuvali.",
            "iPhone storage is full. Free up a little space in iPhone Settings so entries can be saved."
        )
    }
}
