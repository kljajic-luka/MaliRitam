import Foundation
import RhythmDomain
import Testing

private struct PadCase: CustomStringConvertible, Sendable {
    let pad: BedsidePad
    let timers: BedsideTimerState
    let mode: FeedingMode
    var description: String {
        "\(pad) sleep=\(timers.isSleepRunning) nursing=\(timers.isNursingRunning) \(mode)"
    }

    static let all: [PadCase] = BedsidePad.allCases.flatMap { pad in
        BedsideTimerState.allStates.flatMap { timers in
            FeedingMode.allCases.map { PadCase(pad: pad, timers: timers, mode: $0) }
        }
    }
}

@Suite("Bedside pad rule (FL_H1_1)")
struct BedsidePadRuleTests {
    private static let usual = 120.0

    // Expectations read only the pad's own timer, so the matrix also proves timers stay independent.
    @Test("Each pad returns its exact ADR-042 action (3 pads × 4 timer states × 3 modes)", arguments: PadCase.all)
    fileprivate func exactAction(_ item: PadCase) {
        let action = BedsidePadRule.action(
            for: item.pad, timers: item.timers, feedingMode: item.mode, usualBottleVolumeMl: Self.usual)
        let expected: BedsidePadAction
        switch (item.pad, item.mode) {
        case (.sleep, _):
            expected = item.timers.isSleepRunning ? .stopSleep : .startSleep
        case (.diaper, _):
            expected = .openTray([.diaper(.wet), .diaper(.dirty), .diaper(.both)])
        case (.feed, _) where item.timers.isNursingRunning:
            expected = .stopNursing
        case (.feed, .formula):
            expected = .saveUsualBottle(volumeMl: 120)
        case (.feed, .breastfeeding):
            expected = .openTray([.nursing(.left), .nursing(.right)])
        case (.feed, .combo):
            expected = .openTray([.nursing(.left), .nursing(.right), .bottle(volumeMl: 120)])
        }
        #expect(action == expected)
        if case .openTray = expected { #expect(!action.commitsOnTap) } else { #expect(action.commitsOnTap) }
    }

    @Test(
        "The saved bottle amount is the amount the pad shows",
        arguments: [(120.0, 120), (120.4, 120), (5.0, 10), (400.0, 350), (Double.nan, 90), (.infinity, 90)])
    func bottleAmount(raw: Double, expected: Int) {
        #expect(BedsidePadRule.bottleVolumeMl(raw) == expected)
        let formula = BedsidePadRule.action(
            for: .feed, timers: .init(isSleepRunning: true, isNursingRunning: false), feedingMode: .formula,
            usualBottleVolumeMl: raw)
        #expect(formula == .saveUsualBottle(volumeMl: expected))
        let combo = BedsidePadRule.action(
            for: .feed, timers: .init(isSleepRunning: false, isNursingRunning: false), feedingMode: .combo,
            usualBottleVolumeMl: raw)
        #expect(combo == .openTray([.nursing(.left), .nursing(.right), .bottle(volumeMl: expected)]))
    }
}

@Suite("Bedside pad tap guard (FL_H1_2)")
struct BedsidePadTapGuardTests {
    private static let start = Duration.milliseconds(10_000)

    @Test("After a commit only that pad ignores taps, until exactly 1.0 s", arguments: BedsidePad.allCases)
    func commitWindowEdges(pad: BedsidePad) {
        var guardrail = BedsidePadTapGuard()
        #expect(guardrail.accepts(pad, at: .zero))
        guardrail.recordCommit(on: pad, at: Self.start)
        #expect(!guardrail.accepts(pad, at: Self.start))
        #expect(BedsidePad.allCases.filter { $0 != pad }.allSatisfy { guardrail.accepts($0, at: Self.start) })
        #expect(!guardrail.accepts(pad, at: Self.start + .milliseconds(999)))
        #expect(guardrail.accepts(pad, at: Self.start + .milliseconds(1_000)))
    }

    @Test("After the tray opens the pad ignores taps until exactly 0.35 s", arguments: BedsidePad.allCases)
    func trayWindowEdges(pad: BedsidePad) {
        var guardrail = BedsidePadTapGuard()
        guardrail.recordTrayOpened(on: pad, at: Self.start)
        #expect(!guardrail.accepts(pad, at: Self.start + .milliseconds(349)))
        #expect(guardrail.accepts(pad, at: Self.start + .milliseconds(350)))
    }

    @Test("A tray choice saved after opening restarts the full 1.0 s window")
    func choiceSaveRestartsWindow() {
        var guardrail = BedsidePadTapGuard()
        guardrail.recordTrayOpened(on: .diaper, at: Self.start)
        guardrail.recordCommit(on: .diaper, at: Self.start + .milliseconds(200))
        #expect(!guardrail.accepts(.diaper, at: Self.start + .milliseconds(1_199)))
        #expect(guardrail.accepts(.diaper, at: Self.start + .milliseconds(1_200)))
    }

    @Test("A clock reading before the window start releases the pad")
    func uptimeResetNeverSticks() {
        var guardrail = BedsidePadTapGuard()
        guardrail.recordCommit(on: .sleep, at: Self.start)
        #expect(guardrail.accepts(.sleep, at: .milliseconds(5)))
    }
}

@Suite("Bedside night layout rule (FL_H1_3)")
struct BedsideNightLayoutRuleTests {
    private static let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private static func utc(_ iso: String) -> Date {
        (try? Date(iso, strategy: .iso8601)) ?? .distantPast
    }

    private static func bare(_ theme: ResolvedTheme, _ date: Date) -> Bool {
        BedsideNightLayoutRule.showsBareNightHome(resolvedTheme: theme, date: date, timeZone: belgrade)
    }

    @Test(
        "Night look: bare only from 21:00 up to 07:00 local",
        arguments: [
            ("2026-12-20T19:59:00Z", false), ("2026-12-20T20:00:00Z", true), ("2026-12-21T05:59:00Z", true),
            ("2026-12-21T06:00:00Z", false),
        ])
    func nightLookBoundaries(iso: String, bare: Bool) {
        let date = Self.utc(iso)
        #expect(Self.bare(.night, date) == bare)
        #expect(!Self.bare(.day, date))
    }

    @Test("System Dark Mode at 15:00 keeps the full Home")
    func darkModeByDay() {
        let date = Self.utc("2026-12-20T14:00:00Z")
        let theme = ThemeResolver.resolve(
            preference: .system, autoNightHoursEnabled: true, systemIsDark: true, now: date, timeZone: Self.belgrade)
        #expect(theme == .night)
        #expect(!Self.bare(theme, date))
    }

    @Test("At 06:59 automatic hours alone show the Day look, so Home stays full; Dark Mode stays bare")
    func earlyMorningFollowsTheLook() {
        let date = Self.utc("2026-12-21T05:59:00Z")
        let auto = ThemeResolver.resolve(
            preference: .system, autoNightHoursEnabled: true, systemIsDark: false, now: date, timeZone: Self.belgrade)
        let dark = ThemeResolver.resolve(
            preference: .system, autoNightHoursEnabled: true, systemIsDark: true, now: date, timeZone: Self.belgrade)
        #expect(!Self.bare(auto, date))
        #expect(Self.bare(dark, date))
    }

    @Test(
        "DST nights keep the local 21:00 and 07:00 edges",
        arguments: [
            ("2026-10-24T18:59:00Z", false), ("2026-10-24T19:00:00Z", true), ("2026-10-25T00:30:00Z", true),
            ("2026-10-25T05:59:00Z", true), ("2026-10-25T06:00:00Z", false), ("2027-03-27T19:59:00Z", false),
            ("2027-03-27T20:00:00Z", true), ("2027-03-28T04:59:00Z", true), ("2027-03-28T05:00:00Z", false),
        ])
    func dstNights(iso: String, bare: Bool) {
        #expect(Self.bare(.night, Self.utc(iso)) == bare)
    }
}

@Suite("Bedside pill summary (spec §5)")
struct BedsidePillSummaryTests {
    private static let start = Date(timeIntervalSince1970: 1_797_000_000)

    private static func event(_ payload: EventPayload, deleted: Bool = false) -> BabyEvent {
        BabyEvent(
            occurredAtUtc: start, enteredTimeZoneId: "Europe/Belgrade", enteredUtcOffsetSeconds: 3_600,
            payload: payload, createdAtUtc: start, updatedAtUtc: start, deletedAtUtc: deleted ? start : nil)
    }

    @Test("Each saved row names exactly what was written, with delete-entry Undo")
    func savedRows() {
        let rows: [(EventPayload, BedsidePillSummary)] = [
            (.diaper(DiaperDetails(diaperType: .dirty)), .diaper(.dirty)),
            (.diaper(DiaperDetails(diaperType: .both)), .diaper(.both)),
            (.feed(FeedDetails(method: .bottle, volumeMl: 120)), .bottle(volumeMl: 120)),
            (
                .feed(
                    FeedDetails(
                        method: .breast, breastSide: .left, leftDurationSeconds: 420, rightDurationSeconds: 300,
                        endedAtUtc: Self.start.addingTimeInterval(1_200))),
                .feedEnded(durationSeconds: 720)
            ),
            (
                .sleep(SleepDetails(endedAtUtc: Self.start.addingTimeInterval(3_720))),
                .sleepEnded(durationSeconds: 3_720)
            ),
        ]
        for (payload, expected) in rows {
            let summary = BedsidePillSummary(savedEvent: Self.event(payload))
            #expect(summary == expected)
            #expect(summary?.undoScope == .deleteEntry)
            #expect(summary?.offersEdit == true)
        }
    }

    @Test("Timer starts name the side or start time and discard the timer on Undo")
    func timerStarts() {
        let sleep = ActiveSleepDraft(
            startedAtUtc: Self.start, enteredTimeZoneId: "Europe/Belgrade", enteredUtcOffsetSeconds: 3_600,
            createdAtUtc: Self.start)
        let feed = ActiveFeedDraft(
            startedAtUtc: Self.start, enteredTimeZoneId: "Europe/Belgrade", enteredUtcOffsetSeconds: 3_600,
            activeSide: .right, createdAtUtc: Self.start)
        #expect(BedsidePillSummary(startedSleep: sleep) == .sleepStarted(startedAtUtc: Self.start))
        #expect(BedsidePillSummary(startedFeed: feed) == .nursingStarted(.right))
        #expect(BedsidePillSummary.sleepStarted(startedAtUtc: Self.start).undoScope == .discardTimer)
        #expect(BedsidePillSummary.nursingStarted(.left).undoScope == .discardTimer)
    }

    @Test("A saved correction has no Izmeni and no Poništi")
    func editSavedHasNoButtons() {
        #expect(BedsidePillSummary.editSaved.undoScope == .none)
        #expect(!BedsidePillSummary.editSaved.offersEdit)
    }

    @Test("No summary for a deleted entry or a missing detail; a backwards sleep reads zero")
    func noFalseConfirmation() {
        #expect(
            BedsidePillSummary(savedEvent: Self.event(.diaper(DiaperDetails(diaperType: .wet)), deleted: true)) == nil)
        #expect(BedsidePillSummary(savedEvent: Self.event(.diaper(DiaperDetails()))) == nil)
        #expect(BedsidePillSummary(savedEvent: Self.event(.feed(FeedDetails(method: .bottle)))) == nil)
        #expect(BedsidePillSummary(savedEvent: Self.event(.feed(FeedDetails(method: .breast)))) == nil)
        let backwards = SleepDetails(endedAtUtc: Self.start.addingTimeInterval(-60))
        #expect(BedsidePillSummary(savedEvent: Self.event(.sleep(backwards))) == .sleepEnded(durationSeconds: 0))
    }
}

@Suite("Home night stillness (FL-N1, Q18)")
struct HomeNightStillnessTests {
    private static let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private static func still(_ theme: ResolvedTheme, _ iso: String) -> Bool {
        let date = (try? Date(iso, strategy: .iso8601)) ?? .distantPast
        return HomeNightStillness.isStill(resolvedTheme: theme, date: date, timeZone: belgrade)
    }

    @Test("The Night look is still at every hour")
    func nightLookIsAlwaysStill() {
        #expect(Self.still(.night, "2026-12-21T02:08:00Z"))
        #expect(Self.still(.night, "2026-12-21T12:00:00Z"))
    }

    @Test(
        "The Day look is still only from 21:00 up to 07:00 local",
        arguments: [
            ("2026-12-20T19:59:00Z", false), ("2026-12-20T20:00:00Z", true), ("2026-12-21T05:59:00Z", true),
            ("2026-12-21T06:00:00Z", false), ("2026-12-21T12:00:00Z", false),
        ])
    func dayLookFollowsTheClock(iso: String, still: Bool) {
        #expect(Self.still(.day, iso) == still)
    }
}
