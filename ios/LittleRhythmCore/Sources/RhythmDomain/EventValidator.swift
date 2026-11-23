import Foundation

/// Structural validation errors (never clinical or medical judgments).
public enum ValidationError: Error, Equatable, Sendable {
    case futureTimestamp(maxAllowedSkewSeconds: Int)
    case sleepEndBeforeOrEqualStart
    case sleepDurationExceedsMaximum(maxHours: Int)
    case invalidVolumeMl(min: Int, max: Int)
    case breastSideRequiresBreastFeed
    case volumeRequiresBottleFeed
    case invalidTimeZone(String)
    case duplicateSubmission
    case invalidNicknameLength(max: Int)

    // v2 structural errors
    case invalidFeedDurationSeconds(min: Int, max: Int)
    case feedEndBeforeStart
    case feedDurationRequiresBreastFeed
    case bottleContentRequiresBottleFeed
    case stoolNoteRequiresDirtyOrBoth
    case invalidTummyTimeDurationMinutes(min: Int, max: Int)
    case noteTooLong(max: Int)
    case invalidBirthDateIso
}

/// Validates structural integrity of recorded events, baby profiles, and preferences.
public struct EventValidator: Sendable {
    public static let maxFutureSkewSeconds = 300
    public static let maxSleepHours = 24
    public static let minVolumeMl = 1
    public static let maxVolumeMl = 500
    public static let maxNicknameLength = 32
    public static let maxFeedDurationSeconds = 7200
    public static let minTummyTimeMinutes = 1
    public static let maxTummyTimeMinutes = 120
    public static let maxNoteLength = 160

    public init() {}

    public func validateNewEvent(
        occurredAtUtc: Date,
        enteredTimeZoneId: String,
        payload: EventPayload,
        now: Date
    ) throws {
        guard TimeZone(identifier: enteredTimeZoneId) != nil else {
            throw ValidationError.invalidTimeZone(enteredTimeZoneId)
        }

        let latestAllowed = now.addingTimeInterval(TimeInterval(Self.maxFutureSkewSeconds))
        guard occurredAtUtc <= latestAllowed else {
            throw ValidationError.futureTimestamp(maxAllowedSkewSeconds: Self.maxFutureSkewSeconds)
        }

        switch payload {
        case .feed(let details):
            if details.breastSide != nil && details.method != .breast {
                throw ValidationError.breastSideRequiresBreastFeed
            }
            if (details.leftDurationSeconds != nil || details.rightDurationSeconds != nil)
                && details.method != .breast {
                throw ValidationError.feedDurationRequiresBreastFeed
            }
            if let left = details.leftDurationSeconds {
                guard left >= 0 && left <= Self.maxFeedDurationSeconds else {
                    throw ValidationError.invalidFeedDurationSeconds(min: 0, max: Self.maxFeedDurationSeconds)
                }
            }
            if let right = details.rightDurationSeconds {
                guard right >= 0 && right <= Self.maxFeedDurationSeconds else {
                    throw ValidationError.invalidFeedDurationSeconds(min: 0, max: Self.maxFeedDurationSeconds)
                }
            }
            if let endedAt = details.endedAtUtc {
                guard endedAt >= occurredAtUtc else {
                    throw ValidationError.feedEndBeforeStart
                }
                guard endedAt <= latestAllowed else {
                    throw ValidationError.futureTimestamp(maxAllowedSkewSeconds: Self.maxFutureSkewSeconds)
                }
            }
            if details.volumeMl != nil && details.method != .bottle {
                throw ValidationError.volumeRequiresBottleFeed
            }
            if details.bottleContent != nil && details.method != .bottle {
                throw ValidationError.bottleContentRequiresBottleFeed
            }
            if let ml = details.volumeMl {
                guard ml >= Self.minVolumeMl && ml <= Self.maxVolumeMl else {
                    throw ValidationError.invalidVolumeMl(min: Self.minVolumeMl, max: Self.maxVolumeMl)
                }
            }
            _ = try sanitizeNote(details.note)

        case .diaper(let details):
            if details.stoolNote != nil {
                guard details.diaperType == .dirty || details.diaperType == .both else {
                    throw ValidationError.stoolNoteRequiresDirtyOrBoth
                }
            }
            _ = try sanitizeNote(details.note)

        case .sleep(let details):
            guard details.endedAtUtc > occurredAtUtc else {
                throw ValidationError.sleepEndBeforeOrEqualStart
            }
            guard details.endedAtUtc <= latestAllowed else {
                throw ValidationError.futureTimestamp(maxAllowedSkewSeconds: Self.maxFutureSkewSeconds)
            }
            let maxDuration = TimeInterval(Self.maxSleepHours * 3600)
            guard details.endedAtUtc.timeIntervalSince(occurredAtUtc) <= maxDuration else {
                throw ValidationError.sleepDurationExceedsMaximum(maxHours: Self.maxSleepHours)
            }
            _ = try sanitizeNote(details.note)

        case .tummyTime(let details):
            guard details.durationMinutes >= Self.minTummyTimeMinutes
                    && details.durationMinutes <= Self.maxTummyTimeMinutes else {
                throw ValidationError.invalidTummyTimeDurationMinutes(
                    min: Self.minTummyTimeMinutes,
                    max: Self.maxTummyTimeMinutes
                )
            }
            _ = try sanitizeNote(details.note)
        }
    }

    public func validateEvent(_ event: BabyEvent, now: Date) throws {
        try validateNewEvent(
            occurredAtUtc: event.occurredAtUtc,
            enteredTimeZoneId: event.enteredTimeZoneId,
            payload: event.payload,
            now: now
        )
    }

    public func validateSleepStart(
        _ startedAtUtc: Date,
        enteredTimeZoneId: String,
        now: Date
    ) throws {
        guard TimeZone(identifier: enteredTimeZoneId) != nil else {
            throw ValidationError.invalidTimeZone(enteredTimeZoneId)
        }
        let latestAllowed = now.addingTimeInterval(TimeInterval(Self.maxFutureSkewSeconds))
        guard startedAtUtc <= latestAllowed else {
            throw ValidationError.futureTimestamp(maxAllowedSkewSeconds: Self.maxFutureSkewSeconds)
        }
    }

    public func validateFeedStart(
        _ startedAtUtc: Date,
        enteredTimeZoneId: String,
        now: Date
    ) throws {
        guard TimeZone(identifier: enteredTimeZoneId) != nil else {
            throw ValidationError.invalidTimeZone(enteredTimeZoneId)
        }
        let latestAllowed = now.addingTimeInterval(TimeInterval(Self.maxFutureSkewSeconds))
        guard startedAtUtc <= latestAllowed else {
            throw ValidationError.futureTimestamp(maxAllowedSkewSeconds: Self.maxFutureSkewSeconds)
        }
    }

    public func sanitizeNickname(_ raw: String?) throws -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        guard trimmed.count <= Self.maxNicknameLength else {
            throw ValidationError.invalidNicknameLength(max: Self.maxNicknameLength)
        }
        return trimmed
    }

    public func sanitizeNote(_ raw: String?, maxLength: Int = EventValidator.maxNoteLength) throws -> String? {
        guard let raw else { return nil }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return nil
        }
        guard trimmed.count <= maxLength else {
            throw ValidationError.noteTooLong(max: maxLength)
        }
        return trimmed
    }

    public func sanitizePayloadNotes(_ payload: EventPayload) throws -> EventPayload {
        switch payload {
        case .feed(var details):
            details.note = try sanitizeNote(details.note)
            return .feed(details)
        case .diaper(var details):
            details.note = try sanitizeNote(details.note)
            return .diaper(details)
        case .sleep(var details):
            details.note = try sanitizeNote(details.note)
            return .sleep(details)
        case .tummyTime(var details):
            details.note = try sanitizeNote(details.note)
            return .tummyTime(details)
        }
    }

    public func validateBabyProfile(
        _ profile: BabyProfile,
        now: Date,
        timeZone: TimeZone
    ) throws -> BabyProfile {
        var sanitized = profile
        sanitized.nickname = try sanitizeNickname(profile.nickname)

        if let rawBirth = profile.birthDateIso {
            let trimmedBirth = rawBirth.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedBirth.isEmpty {
                sanitized.birthDateIso = nil
            } else {
                guard let birthDate = DevelopmentalStage.parseIsoCalendarDate(trimmedBirth, in: timeZone) else {
                    throw ValidationError.invalidBirthDateIso
                }
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = timeZone
                let birthDay = calendar.startOfDay(for: birthDate)
                let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
                    ?? now.addingTimeInterval(24 * 3600)
                guard birthDay <= tomorrow else {
                    throw ValidationError.invalidBirthDateIso
                }
                sanitized.birthDateIso = trimmedBirth
            }
        }
        return sanitized
    }
}

/// Prevents accidental double-tap duplicates within a short submission window.
public struct DoubleTapGuard: Sendable {
    public let windowSeconds: TimeInterval
    private var lastFingerprint: String?
    private var lastSubmittedAt: Date?

    public init(windowSeconds: TimeInterval = 2.5) {
        self.windowSeconds = windowSeconds
    }

    public mutating func checkAndRecord(fingerprint: String, at now: Date) throws {
        if let prevFingerprint = lastFingerprint,
           let prevDate = lastSubmittedAt,
           prevFingerprint == fingerprint {
            let delta = now.timeIntervalSince(prevDate)
            if delta >= 0 && delta <= windowSeconds {
                throw ValidationError.duplicateSubmission
            }
        }
        lastFingerprint = fingerprint
        lastSubmittedAt = now
    }

    public static func fingerprint(
        offset: QuickTimeOffset,
        payload: EventPayload
    ) -> String {
        let offsetPart: String
        switch offset {
        case .now:
            offsetPart = "now"
        case .minutesAgo(let mins):
            offsetPart = "ago:\(max(0, mins))"
        case .custom(let date):
            offsetPart = "custom:\(Int64(date.timeIntervalSince1970.rounded()))"
        }
        return "\(offsetPart)|\(payloadKey(payload))"
    }

    public static func sleepFingerprint(
        startedAtUtc: Date,
        endedAtUtc: Date
    ) -> String {
        let startSec = Int64(startedAtUtc.timeIntervalSince1970.rounded())
        let endSec = Int64(endedAtUtc.timeIntervalSince1970.rounded())
        return "sleep:\(startSec)-\(endSec)"
    }

    private static func payloadKey(_ payload: EventPayload) -> String {
        switch payload {
        case .feed(let d):
            let method = d.method?.rawValue ?? "none"
            let side = d.breastSide?.rawValue ?? "none"
            let ml = d.volumeMl.map(String.init) ?? "none"
            let lSec = d.leftDurationSeconds.map(String.init) ?? "none"
            let rSec = d.rightDurationSeconds.map(String.init) ?? "none"
            let content = d.bottleContent?.rawValue ?? "none"
            let note = d.note ?? ""
            return "feed:\(method):\(side):\(ml):\(lSec):\(rSec):\(content):\(note)"
        case .diaper(let d):
            let type = d.diaperType?.rawValue ?? "none"
            let stool = d.stoolNote?.rawValue ?? "none"
            let note = d.note ?? ""
            return "diaper:\(type):\(stool):\(note)"
        case .sleep(let d):
            let tags = d.tags.map(\.rawValue).joined(separator: ",")
            let note = d.note ?? ""
            return "sleep:\(Int64(d.endedAtUtc.timeIntervalSince1970.rounded())):\(tags):\(note)"
        case .tummyTime(let d):
            return "tummy:\(d.durationMinutes):\(d.note ?? "")"
        }
    }
}
