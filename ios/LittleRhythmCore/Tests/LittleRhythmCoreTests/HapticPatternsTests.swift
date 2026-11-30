import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Build #1 Haptic Envelope Table (ADR-034, Spec §5)")
struct HapticPatternsTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func clock(hour: Int, minute: Int = 0) -> FixedClock {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let date =
            calendar.date(from: DateComponents(year: 2026, month: 11, day: 29, hour: hour, minute: minute))
            ?? Date(timeIntervalSince1970: 0)
        return FixedClock(now: date, timeZone: belgrade)
    }

    @Test("Daytime envelopes match every exact Spec §5 event, timing, intensity, sharpness, and attack")
    func daytimeEnvelopesMatchSpec() {
        #expect(HapticPatternKind.allCases.count == 7)

        let selectTick = HapticPatternCatalog.envelope(for: .selectTick, nightCalm: false)
        #expect(selectTick.events == [.transient(at: 0.0, intensity: 0.35, sharpness: 0.35)])

        let logCommit = HapticPatternCatalog.envelope(for: .logCommit, nightCalm: false)
        #expect(
            logCommit.events == [
                .transient(at: 0.0, intensity: 0.50, sharpness: 0.30),
                .transient(at: 0.075, intensity: 0.32, sharpness: 0.22),
            ]
        )

        let timerLatch = HapticPatternCatalog.envelope(for: .timerLatch, nightCalm: false)
        #expect(
            timerLatch.events == [
                .continuous(at: 0.0, durationSeconds: 0.045, intensity: 0.25, sharpness: 0.20, attackTime: 0.2),
                .transient(at: 0.045, intensity: 0.55, sharpness: 0.45),
            ]
        )

        let swipeDetent = HapticPatternCatalog.envelope(for: .swipeDetent, nightCalm: false)
        #expect(swipeDetent.events == [.transient(at: 0.0, intensity: 0.55, sharpness: 0.60)])
        #expect(swipeDetent.triggerDragProgress == 0.25)

        let undoSoft = HapticPatternCatalog.envelope(for: .undoSoft, nightCalm: false)
        #expect(
            undoSoft.events == [
                .transient(at: 0.0, intensity: 0.40, sharpness: 0.28),
                .transient(at: 0.060, intensity: 0.22, sharpness: 0.18),
            ]
        )

        let bloom = HapticPatternCatalog.envelope(for: .keepsakeBloom, nightCalm: false)
        #expect(
            bloom.events == [
                .continuous(at: 0.0, durationSeconds: 0.120, intensity: 0.38, sharpness: 0.18),
                .transient(at: 0.090, intensity: 0.42, sharpness: 0.25),
            ]
        )

        let purr = HapticPatternCatalog.envelope(for: .hedgehogPurr, nightCalm: false)
        #expect(purr.events == [.transient(at: 0.0, intensity: 0.25, sharpness: 0.18)])
    }

    @Test("Night Calm envelopes match every exact Spec §5 clamped intensity and sharpness")
    func nightCalmEnvelopesMatchSpec() {
        let selectTick = HapticPatternCatalog.envelope(for: .selectTick, nightCalm: true)
        #expect(selectTick.events == [.transient(at: 0.0, intensity: 0.21, sharpness: 0.20)])

        let logCommit = HapticPatternCatalog.envelope(for: .logCommit, nightCalm: true)
        #expect(
            logCommit.events == [
                .transient(at: 0.0, intensity: 0.30, sharpness: 0.20),
                .transient(at: 0.075, intensity: 0.19, sharpness: 0.18),
            ]
        )

        let timerLatch = HapticPatternCatalog.envelope(for: .timerLatch, nightCalm: true)
        #expect(
            timerLatch.events == [
                .continuous(at: 0.0, durationSeconds: 0.045, intensity: 0.15, sharpness: 0.15, attackTime: 0.2),
                .transient(at: 0.045, intensity: 0.33, sharpness: 0.25),
            ]
        )

        let swipeDetent = HapticPatternCatalog.envelope(for: .swipeDetent, nightCalm: true)
        #expect(swipeDetent.events == [.transient(at: 0.0, intensity: 0.30, sharpness: 0.28)])
        #expect(swipeDetent.triggerDragProgress == 0.25)

        let undoSoft = HapticPatternCatalog.envelope(for: .undoSoft, nightCalm: true)
        #expect(
            undoSoft.events == [
                .transient(at: 0.0, intensity: 0.24, sharpness: 0.20),
                .transient(at: 0.060, intensity: 0.13, sharpness: 0.15),
            ]
        )

        let bloom = HapticPatternCatalog.envelope(for: .keepsakeBloom, nightCalm: true)
        #expect(
            bloom.events == [
                .continuous(at: 0.0, durationSeconds: 0.120, intensity: 0.23, sharpness: 0.15),
                .transient(at: 0.090, intensity: 0.25, sharpness: 0.18),
            ]
        )

        let purr = HapticPatternCatalog.envelope(for: .hedgehogPurr, nightCalm: true)
        #expect(purr.events == [.transient(at: 0.0, intensity: 0.15, sharpness: 0.15)])
    }

    @Test("Clock resolution honors 21:00–07:00 Night Calm boundaries and 25% swipeDetent crossing")
    func clockBoundariesAndSwipeDetentThreshold() {
        #expect(!HapticPatternCatalog.envelope(for: .selectTick, clock: clock(hour: 20, minute: 59)).isNightCalm)
        #expect(HapticPatternCatalog.envelope(for: .selectTick, clock: clock(hour: 21, minute: 0)).isNightCalm)
        #expect(HapticPatternCatalog.envelope(for: .selectTick, clock: clock(hour: 6, minute: 59)).isNightCalm)
        #expect(!HapticPatternCatalog.envelope(for: .selectTick, clock: clock(hour: 7, minute: 0)).isNightCalm)
        #expect(HapticPatternCatalog.envelope(for: .logCommit, hour: 3).isNightCalm)
        #expect(!HapticPatternCatalog.envelope(for: .logCommit, hour: 15).isNightCalm)

        #expect(!HapticPatternCatalog.shouldFireSwipeDetent(previousProgress: 0.10, currentProgress: 0.24))
        #expect(HapticPatternCatalog.shouldFireSwipeDetent(previousProgress: 0.24, currentProgress: 0.25))
        #expect(!HapticPatternCatalog.shouldFireSwipeDetent(previousProgress: 0.25, currentProgress: 0.40))
    }

    @Test("Global safety invariants hold across every pattern in Day and Night Calm")
    func globalEnvelopeInvariants() {
        for pattern in HapticPatternKind.allCases {
            let day = HapticPatternCatalog.envelope(for: pattern, nightCalm: false)
            let night = HapticPatternCatalog.envelope(for: pattern, nightCalm: true)
            #expect(!day.events.isEmpty && day.events.count == night.events.count)
            #expect(day.totalDurationSeconds <= HapticPatternCatalog.maxEnvelopeDurationSeconds)
            #expect(night.totalDurationSeconds <= HapticPatternCatalog.maxEnvelopeDurationSeconds)
            #expect(night.maxSharpness <= HapticPatternCatalog.maxNightCalmSharpness)

            for (dayEvent, nightEvent) in zip(day.events, night.events) {
                #expect(dayEvent.eventType == nightEvent.eventType)
                #expect(dayEvent.relativeTimeSeconds == nightEvent.relativeTimeSeconds)
                #expect(dayEvent.durationSeconds == nightEvent.durationSeconds)
                #expect(dayEvent.attackTime == nightEvent.attackTime)
                #expect((0.0...1.0).contains(dayEvent.intensity) && (0.0...1.0).contains(nightEvent.intensity))
                #expect((0.0...1.0).contains(dayEvent.sharpness) && (0.0...1.0).contains(nightEvent.sharpness))
                #expect(nightEvent.intensity < dayEvent.intensity)
                #expect(nightEvent.sharpness <= dayEvent.sharpness)
                if dayEvent.eventType == .continuous {
                    #expect(dayEvent.durationSeconds > 0)
                } else {
                    #expect(dayEvent.durationSeconds == 0)
                }
            }
        }

        for nightCalm in [false, true] {
            let undo = HapticPatternCatalog.envelope(for: .undoSoft, nightCalm: nightCalm)
            #expect(undo.events.count == 2)
            #expect(undo.events[1].intensity < undo.events[0].intensity)
            #expect(undo.events[1].sharpness < undo.events[0].sharpness)
        }
    }
}
