import Foundation

/// Structural validation errors for private local `Nega i terapija` records.
public enum CareValidationError: Error, Equatable, Sendable {
    case emptyItemName
    case itemNameTooLong(max: Int)
    case pediatricianNoteTooLong(max: Int)
    case entryNoteTooLong(max: Int)
    case caregiverNameTooLong(max: Int)
    case futureTimestamp(maxAllowedSkewSeconds: Int)
    case invalidTimeZone(String)
    case recentDuplicateEntry(itemId: UUID, lastRecordedAtUtc: Date)
}

/// Validates structural boundaries of private `Nega i terapija` items and entries.
public struct CareValidator: Sendable {
    public static let maxItemNameLength = 60
    public static let maxPediatricianNoteLength = 240
    public static let maxEntryNoteLength = 160
    public static let maxCaregiverNameLength = 32
    public static let maxFutureSkewSeconds = 300
    public static let duplicateWindowSeconds: TimeInterval = 30 * 60

    public init() {}

    public func validateItem(
        name: String,
        pediatricianNote: String?
    ) throws -> (name: String, pediatricianNote: String?) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else {
            throw CareValidationError.emptyItemName
        }
        guard trimmedName.count <= Self.maxItemNameLength else {
            throw CareValidationError.itemNameTooLong(max: Self.maxItemNameLength)
        }

        let cleanNote: String?
        if let rawNote = pediatricianNote {
            let trimmedNote = rawNote.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedNote.isEmpty {
                cleanNote = nil
            } else {
                guard trimmedNote.count <= Self.maxPediatricianNoteLength else {
                    throw CareValidationError.pediatricianNoteTooLong(max: Self.maxPediatricianNoteLength)
                }
                cleanNote = trimmedNote
            }
        } else {
            cleanNote = nil
        }

        return (name: trimmedName, pediatricianNote: cleanNote)
    }

    public func validateEntry(
        recordedAtUtc: Date,
        enteredTimeZoneId: String,
        loggedByName: String?,
        note: String?,
        lastEntryForItem: CareEntry?,
        bypassDuplicateGuard: Bool,
        now: Date
    ) throws -> (loggedByName: String?, note: String?) {
        guard TimeZone(identifier: enteredTimeZoneId) != nil else {
            throw CareValidationError.invalidTimeZone(enteredTimeZoneId)
        }

        let latestAllowed = now.addingTimeInterval(TimeInterval(Self.maxFutureSkewSeconds))
        guard recordedAtUtc <= latestAllowed else {
            throw CareValidationError.futureTimestamp(maxAllowedSkewSeconds: Self.maxFutureSkewSeconds)
        }

        let cleanCaregiver: String?
        if let rawCaregiver = loggedByName {
            let trimmed = rawCaregiver.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                cleanCaregiver = nil
            } else {
                guard trimmed.count <= Self.maxCaregiverNameLength else {
                    throw CareValidationError.caregiverNameTooLong(max: Self.maxCaregiverNameLength)
                }
                cleanCaregiver = trimmed
            }
        } else {
            cleanCaregiver = nil
        }

        let cleanNote: String?
        if let rawNote = note {
            let trimmed = rawNote.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty {
                cleanNote = nil
            } else {
                guard trimmed.count <= Self.maxEntryNoteLength else {
                    throw CareValidationError.entryNoteTooLong(max: Self.maxEntryNoteLength)
                }
                cleanNote = trimmed
            }
        } else {
            cleanNote = nil
        }

        if !bypassDuplicateGuard, let last = lastEntryForItem, !last.isDeleted {
            if abs(recordedAtUtc.timeIntervalSince(last.recordedAtUtc)) < Self.duplicateWindowSeconds {
                throw CareValidationError.recentDuplicateEntry(
                    itemId: last.itemId,
                    lastRecordedAtUtc: last.recordedAtUtc
                )
            }
        }

        return (loggedByName: cleanCaregiver, note: cleanNote)
    }
}
