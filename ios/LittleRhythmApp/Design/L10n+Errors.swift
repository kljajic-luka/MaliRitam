import Foundation
import LittleRhythmCore

extension L10n {
    public func errorMessage(for error: Error) -> String {
        if let validation = error as? ValidationError {
            return validationErrorMessage(validation)
        }
        if let careValidation = error as? CareValidationError {
            return careValidationErrorMessage(careValidation)
        }
        if let backupError = error as? JSONBackupError {
            return backupErrorMessage(backupError)
        }
        if let cryptoError = error as? BackupCryptoError {
            return cryptoErrorMessage(cryptoError)
        }
        if let webError = error as? LegacyWebImportError {
            return legacyWebImportErrorMessage(webError)
        }
        if let csvError = error as? ExternalCSVImportError {
            return externalCSVImportErrorMessage(csvError)
        }
        if let storageError = error as? StorageError,
            let message = storageErrorMessage(storageError)
        {
            return message
        }
        return pick("Došlo je do greške pri čuvanju zapisa.", "Could not save the entry.")
    }

    private func validationErrorMessage(_ validation: ValidationError) -> String {
        if let message = feedValidationMessage(validation) {
            return message
        }
        if let message = sleepAndActivityValidationMessage(validation) {
            return message
        }
        return generalValidationMessage(validation)
    }

    private func feedValidationMessage(_ validation: ValidationError) -> String? {
        switch validation {
        case .invalidVolumeMl(let min, let max):
            return pick(
                "Količina u ml mora biti između \(min) i \(max).",
                "Volume in ml must be between \(min) and \(max)."
            )
        case .breastSideRequiresBreastFeed:
            return pick(
                "Strana dojenja važi samo kada je izabrano dojenje.",
                "Breast side applies only when breastfeed is selected."
            )
        case .volumeRequiresBottleFeed:
            return pick("Količina u ml važi samo za flašicu.", "Volume in ml applies only to bottle feeds.")
        case .invalidFeedDurationSeconds(let min, let max):
            let maxMins = max / 60
            return pick(
                "Trajanje podoja mora biti između \(min) i \(maxMins) min.",
                "Nursing duration must be between \(min) and \(maxMins) min."
            )
        case .feedEndBeforeStart:
            return pick("Kraj hranjenja ne može biti pre početka.", "Feed end time cannot be before start time.")
        case .feedDurationRequiresBreastFeed:
            return pick(
                "Trajanje po strani važi samo kada je izabrano dojenje.",
                "Side duration applies only when breastfeeding is selected."
            )
        case .bottleContentRequiresBottleFeed:
            return pick("Vrsta mleka važi samo za flašicu.", "Bottle contents apply only to bottle feeds.")
        default:
            return nil
        }
    }

    private func sleepAndActivityValidationMessage(_ validation: ValidationError) -> String? {
        switch validation {
        case .sleepEndBeforeOrEqualStart:
            return pick(
                "Kraj spavanja mora biti posle početka spavanja.",
                "Sleep end time must be after the start time."
            )
        case .sleepDurationExceedsMaximum(let maxHours):
            let formattedHours = SerbianFormatter.formatHoursCount(maxHours, locale: locale)
            return pick(
                "Trajanje spavanja u jednom zapisu može biti najviše \(formattedHours).",
                "A single sleep entry can be at most \(formattedHours)."
            )
        case .stoolNoteRequiresDirtyOrBoth:
            return pick(
                "Opis stolice može da se sačuva samo uz prljavu ili kombinovanu pelenu.",
                "Stool appearance applies only when diaper is dirty or both."
            )
        case .invalidTummyTimeDurationMinutes(let min, let max):
            return pick(
                "Vreme na stomaku mora biti između \(min) i \(max) min.",
                "Tummy time must be between \(min) and \(max) min."
            )
        default:
            return nil
        }
    }

    private func generalValidationMessage(_ validation: ValidationError) -> String {
        switch validation {
        case .futureTimestamp:
            return pick(
                "Izabrano vreme je previše unapred u odnosu na sat uređaja.",
                "Selected time is too far ahead of the device clock."
            )
        case .invalidTimeZone:
            return pick("Vremenska zona uređaja nije prepoznata.", "Device time zone could not be recognized.")
        case .duplicateSubmission:
            return pick("Isti unos je upravo sačuvan.", "The same entry was just saved.")
        case .invalidNicknameLength(let max):
            return pick("Nadimak može imati najviše \(max) znakova.", "Nickname can be at most \(max) characters.")
        case .noteTooLong(let max):
            return pick("Beleška može imati najviše \(max) znakova.", "Note can be at most \(max) characters.")
        case .invalidBirthDateIso:
            return pick(
                "Datum rođenja nije u ispravnom obliku ili je u budućnosti.",
                "Birth date must be valid and not in the future."
            )
        default:
            return pick("Došlo je do greške pri čuvanju zapisa.", "Could not save the entry.")
        }
    }

    private func careValidationErrorMessage(_ careValidation: CareValidationError) -> String {
        switch careValidation {
        case .emptyItemName:
            return pick("Naziv stavke ne može biti prazan.", "Item name cannot be empty.")
        case .itemNameTooLong(let max):
            return pick(
                "Naziv stavke može imati najviše \(max) znakova.",
                "Item name can be at most \(max) characters."
            )
        case .pediatricianNoteTooLong(let max), .entryNoteTooLong(let max):
            return pick("Beleška može imati najviše \(max) znakova.", "Note can be at most \(max) characters.")
        case .caregiverNameTooLong(let max):
            return pick(
                "Ime osobe može imati najviše \(max) znakova.",
                "Caregiver name can be at most \(max) characters."
            )
        case .futureTimestamp:
            return pick(
                "Izabrano vreme je previše unapred u odnosu na sat uređaja.",
                "Selected time is too far ahead of the device clock."
            )
        case .invalidTimeZone:
            return pick("Vremenska zona uređaja nije prepoznata.", "Device time zone could not be recognized.")
        case .recentDuplicateEntry:
            return pick(
                "Ova beleška je već nedavno sačuvana (zaštita od slučajnog duplog dodira).",
                "This note was already saved recently (accidental double-tap check)."
            )
        }
    }

    // MARK: - Storage Unavailable Recovery

    public var storageUnavailableTitle: String {
        pick(
            "Sveska trenutno ne može da se otvori",
            "Notebook cannot be opened right now"
        )
    }

    public var storageUnavailableBody: String {
        pick(
            "Tvoji dosadašnji zapisi na ovom iPhone-u nisu obrisani. Novi unosi su privremeno pauzirani dok se lokalna baza ponovo ne poveže.",
            "Your existing records on this iPhone have not been erased. New entries are paused until local storage reconnects."
        )
    }

    public var storageUnavailableGuidance: String {
        pick(
            "Pokušaj ponovo sada ili podeli tehničku dijagnostiku bez ličnih podataka ako se poruka ponovi.",
            "Try again now, or share a zero-personal-data diagnostic report if this keeps happening."
        )
    }

    public var storageUnavailableRetryAction: String {
        pick("Pokušaj ponovo", "Try again")
    }

    public var storageUnavailableShareDiagnosticsAction: String {
        pick("Podeli dijagnostiku", "Share diagnostics")
    }

    public var storageUnavailableRetryHint: String {
        pick(
            "Ponovo pokušava da poveže lokalnu bazu na uređaju.",
            "Attempts to reconnect to local storage on this device."
        )
    }

    public var storageUnavailableShareDiagnosticsHint: String {
        pick(
            "Otvara list za deljenje tehničkog izveštaja bez podataka o bebi.",
            "Opens the share sheet with a technical report containing no baby data."
        )
    }
}
