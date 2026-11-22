import Foundation
import Testing
@testable import LittleRhythmCore

@Suite("EventValidator & CareValidator")
struct EventValidatorTests {
    private let validator = EventValidator()
    private let careValidator = CareValidator()
    private let now = SyntheticFixtures.date(
        in: SyntheticFixtures.belgradeTZ,
        year: 2026,
        month: 11,
        day: 21,
        hour: 14,
        minute: 30
    )

    @Test("Sparse feed and diaper entries without details are valid")
    func sparseFeedAndDiaperAreValid() throws {
        try validator.validateNewEvent(
            occurredAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .feed(FeedDetails()),
            now: now
        )
        try validator.validateNewEvent(
            occurredAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .diaper(DiaperDetails()),
            now: now
        )
    }

    @Test("Future timestamp skew enforces 300-second ceiling")
    func futureSkewBoundaries() throws {
        let withinSkew = now.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
        try validator.validateNewEvent(
            occurredAtUtc: withinSkew,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .diaper(DiaperDetails(diaperType: .wet)),
            now: now
        )

        let beyondSkew = now.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds + 1))
        #expect(
            throws: ValidationError.futureTimestamp(maxAllowedSkewSeconds: EventValidator.maxFutureSkewSeconds)
        ) {
            try validator.validateNewEvent(
                occurredAtUtc: beyondSkew,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .diaper(DiaperDetails(diaperType: .wet)),
                now: now
            )
        }
    }

    @Test("Sleep validates end strictly after start and max 24h duration")
    func sleepOrderAndDurationLimits() throws {
        let start = now.addingTimeInterval(-3600)
        #expect(throws: ValidationError.sleepEndBeforeOrEqualStart) {
            try validator.validateNewEvent(
                occurredAtUtc: start,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .sleep(SleepDetails(endedAtUtc: start)),
                now: now
            )
        }

        #expect(throws: ValidationError.sleepEndBeforeOrEqualStart) {
            try validator.validateNewEvent(
                occurredAtUtc: start,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .sleep(SleepDetails(endedAtUtc: start.addingTimeInterval(-60))),
                now: now
            )
        }

        let exactMaxStart = now.addingTimeInterval(-24 * 3600)
        try validator.validateNewEvent(
            occurredAtUtc: exactMaxStart,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .sleep(SleepDetails(endedAtUtc: now)),
            now: now
        )

        let overMaxStart = now.addingTimeInterval(-(24 * 3600 + 60))
        #expect(throws: ValidationError.sleepDurationExceedsMaximum(maxHours: 24)) {
            try validator.validateNewEvent(
                occurredAtUtc: overMaxStart,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .sleep(SleepDetails(endedAtUtc: now)),
                now: now
            )
        }
    }

    @Test("Bottle volume bounds and feed cross-field consistency")
    func bottleVolumeBoundsAndCrossFieldRules() throws {
        for validMl in [1, 120, 500] {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .bottle, volumeMl: validMl)),
                now: now
            )
        }

        for invalidMl in [0, -15, 501] {
            #expect(throws: ValidationError.invalidVolumeMl(min: 1, max: 500)) {
                try validator.validateNewEvent(
                    occurredAtUtc: now,
                    enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                    payload: .feed(FeedDetails(method: .bottle, volumeMl: invalidMl)),
                    now: now
                )
            }
        }

        #expect(throws: ValidationError.breastSideRequiresBreastFeed) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .bottle, breastSide: .left)),
                now: now
            )
        }

        #expect(throws: ValidationError.volumeRequiresBottleFeed) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .breast, volumeMl: 90)),
                now: now
            )
        }
    }

    @Test("Invalid timezone identifier is rejected")
    func invalidTimeZoneRejected() {
        #expect(throws: ValidationError.invalidTimeZone("Mars/Olympus")) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: "Mars/Olympus",
                payload: .diaper(DiaperDetails()),
                now: now
            )
        }
    }

    @Test("Optional baby nickname trims whitespace and enforces 32-char limit")
    func sanitizeNickname() throws {
        #expect(try validator.sanitizeNickname(nil) == nil)
        #expect(try validator.sanitizeNickname("   \n\t  ") == nil)
        #expect(try validator.sanitizeNickname("  Sunce  ") == "Sunce")

        let maxAllowed = String(repeating: "a", count: EventValidator.maxNicknameLength)
        #expect(try validator.sanitizeNickname(maxAllowed) == maxAllowed)

        let tooLong = String(repeating: "a", count: EventValidator.maxNicknameLength + 1)
        #expect(throws: ValidationError.invalidNicknameLength(max: 32)) {
            _ = try validator.sanitizeNickname(tooLong)
        }
    }

    @Test("Tummy time validates 1...120 minute range")
    func tummyTimeDurationBounds() throws {
        for valid in [1, 3, 120] {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .tummyTime(TummyTimeDetails(durationMinutes: valid)),
                now: now
            )
        }

        for invalid in [0, -5, 121] {
            #expect(throws: ValidationError.invalidTummyTimeDurationMinutes(min: 1, max: 120)) {
                try validator.validateNewEvent(
                    occurredAtUtc: now,
                    enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                    payload: .tummyTime(TummyTimeDetails(durationMinutes: invalid)),
                    now: now
                )
            }
        }
    }

    @Test("StoolNote is valid only for dirty or both diapers")
    func stoolNoteRequiresDirtyOrBoth() throws {
        try validator.validateNewEvent(
            occurredAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .diaper(DiaperDetails(diaperType: .dirty, stoolNote: .mustard)),
            now: now
        )
        try validator.validateNewEvent(
            occurredAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .diaper(DiaperDetails(diaperType: .both, stoolNote: .yellowGreen)),
            now: now
        )

        #expect(throws: ValidationError.stoolNoteRequiresDirtyOrBoth) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .diaper(DiaperDetails(diaperType: .wet, stoolNote: .mustard)),
                now: now
            )
        }
        #expect(throws: ValidationError.stoolNoteRequiresDirtyOrBoth) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .diaper(DiaperDetails(diaperType: nil, stoolNote: .seedy)),
                now: now
            )
        }
    }

    @Test("Feed v2 durations, bottleContent, and end timestamp boundaries")
    func feedV2DurationsAndBottleContent() throws {
        try validator.validateNewEvent(
            occurredAtUtc: now.addingTimeInterval(-600),
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            payload: .feed(FeedDetails(
                method: .breast,
                breastSide: .both,
                leftDurationSeconds: 300,
                rightDurationSeconds: 300,
                endedAtUtc: now
            )),
            now: now
        )

        #expect(throws: ValidationError.invalidFeedDurationSeconds(min: 0, max: 7200)) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .breast, leftDurationSeconds: 7201)),
                now: now
            )
        }

        #expect(throws: ValidationError.feedDurationRequiresBreastFeed) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .bottle, leftDurationSeconds: 60)),
                now: now
            )
        }

        #expect(throws: ValidationError.bottleContentRequiresBottleFeed) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .breast, bottleContent: .formula)),
                now: now
            )
        }

        #expect(throws: ValidationError.feedEndBeforeStart) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .feed(FeedDetails(method: .breast, endedAtUtc: now.addingTimeInterval(-1))),
                now: now
            )
        }
    }

    @Test("Event note limit (160) and BabyProfile birthDateIso validation")
    func noteAndBabyProfileValidation() throws {
        let tooLongNote = String(repeating: "x", count: 161)
        #expect(throws: ValidationError.noteTooLong(max: 160)) {
            try validator.validateNewEvent(
                occurredAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                payload: .tummyTime(TummyTimeDetails(durationMinutes: 4, note: tooLongNote)),
                now: now
            )
        }

        let validProfile = try validator.validateBabyProfile(
            BabyProfile(nickname: "  Lana ", birthDateIso: "2026-10-15"),
            now: now,
            timeZone: SyntheticFixtures.belgradeTZ
        )
        #expect(validProfile.nickname == "Lana")
        #expect(validProfile.birthDateIso == "2026-10-15")

        #expect(throws: ValidationError.invalidBirthDateIso) {
            _ = try validator.validateBabyProfile(
                BabyProfile(birthDateIso: "2026-02-30"),
                now: now,
                timeZone: SyntheticFixtures.belgradeTZ
            )
        }
        #expect(throws: ValidationError.invalidBirthDateIso) {
            _ = try validator.validateBabyProfile(
                BabyProfile(birthDateIso: "2027-01-01"),
                now: now,
                timeZone: SyntheticFixtures.belgradeTZ
            )
        }
    }

    @Test("CareValidator enforces item/entry bounds and 30-min duplicate guard")
    func careValidatorBoundsAndDuplicateGuard() throws {
        #expect(throws: CareValidationError.emptyItemName) {
            _ = try careValidator.validateItem(name: "   ", pediatricianNote: nil)
        }
        #expect(throws: CareValidationError.itemNameTooLong(max: 60)) {
            _ = try careValidator.validateItem(name: String(repeating: "a", count: 61), pediatricianNote: nil)
        }
        #expect(throws: CareValidationError.pediatricianNoteTooLong(max: 240)) {
            _ = try careValidator.validateItem(name: "Vitamin D", pediatricianNote: String(repeating: "b", count: 241))
        }

        let itemId = UUID()
        let lastEntry = CareEntry(
            babyId: BabyProfile.defaultBabyId,
            itemId: itemId,
            itemNameSnapshot: "Vitamin D",
            actionVerb: .giving,
            recordedAtUtc: now.addingTimeInterval(-10 * 60),
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            enteredUtcOffsetSeconds: 3600,
            createdAtUtc: now,
            updatedAtUtc: now
        )

        #expect(throws: CareValidationError.recentDuplicateEntry(itemId: itemId, lastRecordedAtUtc: lastEntry.recordedAtUtc)) {
            _ = try careValidator.validateEntry(
                recordedAtUtc: now,
                enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
                loggedByName: "Ana",
                note: nil,
                lastEntryForItem: lastEntry,
                bypassDuplicateGuard: false,
                now: now
            )
        }

        let bypassed = try careValidator.validateEntry(
            recordedAtUtc: now,
            enteredTimeZoneId: SyntheticFixtures.belgradeTZ.identifier,
            loggedByName: " Ana ",
            note: "   ",
            lastEntryForItem: lastEntry,
            bypassDuplicateGuard: true,
            now: now
        )
        #expect(bypassed.loggedByName == "Ana")
        #expect(bypassed.note == nil)
    }
}
