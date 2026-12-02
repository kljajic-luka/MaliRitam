import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Build #1 Quiet & Physical Motion Resolver (ADR-034, Spec §4)")
struct MotionResolverTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func date(hour: Int, minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: 2026, month: 11, day: 29, hour: hour, minute: minute)
        return calendar.date(from: comps) ?? Date(timeIntervalSince1970: 0)
    }

    @Test("Daytime tokens match every exact Spec §4 curve, delay, scale, and stagger")
    func daytimeTokensMatchSpec() {
        #expect(MotionResolver.saveCommitDelaySeconds == 0.0)
        #expect(MotionResolver.minEntranceScale == 0.94)

        let press = MotionResolver.resolve(.press, reduceMotion: false, hour: 12)
        #expect(press.curve == .easeOut(duration: 0.10))
        #expect(press.exitCurve == .spring(duration: 0.18, bounce: 0.0))
        #expect(press.scaleOnPress == 0.97 && press.opacityOnPress == 1.0)

        let select = MotionResolver.resolve(.select, reduceMotion: false, hour: 12)
        #expect(select.curve == .spring(duration: 0.22, bounce: 0.0))

        let number = MotionResolver.resolve(.number, reduceMotion: false, hour: 12)
        #expect(number.curve == .spring(duration: 0.28, bounce: 0.0))
        #expect(number.entryDelaySeconds == 0.06 && number.allowsNumericTransition)

        let tab = MotionResolver.resolve(.tab, reduceMotion: false, hour: 12)
        #expect(tab.curve == .crossfade(duration: 0.18))
        #expect(tab.tabPillCurve == .spring(duration: 0.25, bounce: 0.0))
        #expect(tab.contentOffsetPoints == 0.0 && !tab.allowsSymbolBounce)

        let appear = MotionResolver.resolve(.appear, reduceMotion: false, hour: 12)
        #expect(appear.curve == .spring(duration: 0.42, bounce: 0.05))
        #expect(appear.staggerStepSeconds == 0.04 && appear.maxStaggeredItems == 6)
        #expect(abs(appear.staggerDelay(forIndex: 5) - 0.20) < 0.0001)
        #expect(abs(appear.staggerDelay(forIndex: 9) - 0.20) < 0.0001)

        let sheet = MotionResolver.resolve(.sheet, reduceMotion: false, hour: 12)
        #expect(sheet.curve == .spring(duration: 0.42, bounce: 0.05))
        #expect(sheet.exitCurve == .spring(duration: 0.29, bounce: 0.0))
        #expect(abs((sheet.exitCurve?.durationSeconds ?? 0) / sheet.curve.durationSeconds - 0.6905) < 0.01)

        let celebrate = MotionResolver.resolve(.celebrate, reduceMotion: false, hour: 12)
        #expect(celebrate.curve == .spring(duration: 0.45, bounce: 0.25))
        #expect(celebrate.celebrateTotalMaxSeconds == 0.7 && celebrate.allowsSymbolReplace)
        #expect(celebrate.celebrateKeyframeScales == [1.0, 1.12, 0.98, 1.0])

        let draw = MotionResolver.resolve(.draw, reduceMotion: false, hour: 12)
        #expect(draw.curve == .spring(duration: 0.55, bounce: 0.0) && draw.staggerStepSeconds == 0.03)

        let idle = MotionResolver.resolve(.idle, reduceMotion: false, hour: 12)
        #expect(idle.curve == .easeInOut(duration: 3.2) && idle.allowsIdleBreathe && idle.allowsIdleBlink)
        let timer = MotionResolver.resolve(.timerActive, reduceMotion: false, hour: 12)
        #expect(timer.curve == .easeInOut(duration: 2.4) && timer.timerActiveMinOpacity == 0.75)
    }

    @Test("Night Calm (21:00–07:00) applies exact Spec §4 softer scales, slower springs, and zero routine bounce")
    func nightCalmBoundariesAndTokens() {
        #expect(!MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 20, minute: 59), timeZone: belgrade)))
        #expect(MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 21, minute: 0), timeZone: belgrade)))
        #expect(MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 6, minute: 59), timeZone: belgrade)))
        #expect(!MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 7, minute: 0), timeZone: belgrade)))

        let twoAM = FixedClock(now: date(hour: 2, minute: 0), timeZone: belgrade)
        let press = MotionResolver.resolve(.press, reduceMotion: false, clock: twoAM)
        #expect(press.isNightCalm && press.scaleOnPress == 0.98 && press.opacityOnPress == 1.0)
        #expect(press.curve == .easeOut(duration: 0.12))
        #expect(press.exitCurve == .spring(duration: 0.22, bounce: 0.0))

        let select = MotionResolver.resolve(.select, reduceMotion: false, clock: twoAM)
        #expect(select.curve == .spring(duration: 0.26, bounce: 0.0))

        let number = MotionResolver.resolve(.number, reduceMotion: false, clock: twoAM)
        #expect(number.curve == .spring(duration: 0.32, bounce: 0.0) && number.entryDelaySeconds == 0.06)

        let tab = MotionResolver.resolve(.tab, reduceMotion: false, clock: twoAM)
        #expect(tab.curve == .crossfade(duration: 0.20))
        #expect(tab.tabPillCurve == .spring(duration: 0.28, bounce: 0.0))

        let appear = MotionResolver.resolve(.appear, reduceMotion: false, clock: twoAM)
        #expect(appear.curve == .spring(duration: 0.42, bounce: 0.0) && appear.staggerStepSeconds == 0)

        let sheet = MotionResolver.resolve(.sheet, reduceMotion: false, clock: twoAM)
        #expect(sheet.curve == .spring(duration: 0.48, bounce: 0.0))
        #expect(sheet.exitCurve == .spring(duration: 0.32, bounce: 0.0))

        let celebrate = MotionResolver.resolve(.celebrate, reduceMotion: false, clock: twoAM)
        #expect(celebrate.curve == .spring(duration: 0.50, bounce: 0.08))

        let draw = MotionResolver.resolve(.draw, reduceMotion: false, clock: twoAM)
        #expect(draw.curve == .spring(duration: 0.60, bounce: 0.0))

        let idle = MotionResolver.resolve(.idle, reduceMotion: false, clock: twoAM)
        #expect(idle.curve == .none && !idle.allowsIdleBreathe && idle.repeatingPeriodSeconds == nil)
    }

    @Test("Reduce Motion uses exact Spec §4 opacity press (0.88, 100/140 ms) and 160 ms crossfades")
    func reduceMotionFallbacks() {
        let press = MotionResolver.resolve(.press, reduceMotion: true, hour: 12)
        #expect(press.curve == .easeOut(duration: 0.10) && press.exitCurve == .easeOut(duration: 0.14))
        #expect(press.scaleOnPress == 1.0 && press.opacityOnPress == 0.88)

        #expect(MotionResolver.resolve(.select, reduceMotion: true, hour: 12).curve == .crossfade(duration: 0.16))

        let number = MotionResolver.resolve(.number, reduceMotion: true, hour: 12)
        #expect(number.curve == .crossfade(duration: 0.16) && number.entryDelaySeconds == 0)
        #expect(!number.allowsNumericTransition)

        let tab = MotionResolver.resolve(.tab, reduceMotion: true, hour: 12)
        #expect(tab.curve == .crossfade(duration: 0.16) && tab.tabPillCurve == .crossfade(duration: 0.16))
        #expect(tab.contentOffsetPoints == 0 && !tab.allowsSymbolBounce)

        let appear = MotionResolver.resolve(.appear, reduceMotion: true, hour: 12)
        #expect(appear.curve == .crossfade(duration: 0.16) && appear.staggerStepSeconds == 0)

        let sheet = MotionResolver.resolve(.sheet, reduceMotion: true, hour: 12)
        #expect(sheet.curve == .crossfade(duration: 0.16) && sheet.exitCurve == .crossfade(duration: 0.16))

        let celebrate = MotionResolver.resolve(.celebrate, reduceMotion: true, hour: 12)
        #expect(celebrate.curve == .crossfade(duration: 0.16) && !celebrate.allowsSymbolReplace)
        #expect(celebrate.celebrateKeyframeScales == [1.0])

        let draw = MotionResolver.resolve(.draw, reduceMotion: true, hour: 12)
        #expect(draw.curve == .crossfade(duration: 0.16) && draw.staggerStepSeconds == 0)

        let idle = MotionResolver.resolve(.idle, reduceMotion: true, hour: 12)
        #expect(idle.curve == .none && !idle.allowsIdleBreathe && !idle.allowsIdleBlink)
        let timer = MotionResolver.resolve(.timerActive, reduceMotion: true, hour: 12)
        #expect(timer.curve == .none && timer.timerActiveMinOpacity == 1.0)
    }

    @Test("Undo pill motion spec matches Spec §4 Day/Night/RM enter & exit curves and rubber-band thresholds")
    func toastMotionSpecAndRubberBand() {
        let dayToast = MotionResolver.resolveToast(reduceMotion: false, hour: 12)
        #expect(dayToast.entryDelaySeconds == 0.11)
        #expect(dayToast.enterCurve == .spring(duration: 0.35, bounce: 0.16))
        #expect(dayToast.exitCurve == .spring(duration: 0.24, bounce: 0.0))
        #expect(dayToast.flickExitCurve == .spring(duration: 0.22, bounce: 0.0))
        #expect(dayToast.snapBackCurve == .spring(duration: 0.25, bounce: 0.15))
        #expect(dayToast.enterOffsetY == 28.0 && dayToast.enterScale == 0.94)
        #expect(!dayToast.shouldDismissOnDragEnd(translationY: 23.9, velocityY: 110.0))
        #expect(dayToast.shouldDismissOnDragEnd(translationY: 24.0, velocityY: 0))
        #expect(dayToast.shouldDismissOnDragEnd(translationY: 10.0, velocityY: 110.1))
        #expect(dayToast.rubberBandOffset(forRawDragY: 15.0) == 15.0)
        let upward = dayToast.rubberBandOffset(forRawDragY: -100.0)
        #expect(upward < 0 && upward > -60.0)

        let nightToast = MotionResolver.resolveToast(reduceMotion: false, hour: 2)
        #expect(nightToast.entryDelaySeconds == 0.11)
        #expect(nightToast.enterCurve == .spring(duration: 0.35, bounce: 0.08))
        #expect(nightToast.exitCurve == .spring(duration: 0.26, bounce: 0.0))

        let rmToast = MotionResolver.resolveToast(reduceMotion: true, hour: 12)
        #expect(rmToast.entryDelaySeconds == 0 && rmToast.enterOffsetY == 0 && rmToast.enterScale == 1.0)
        #expect(rmToast.enterCurve == .crossfade(duration: 0.16) && rmToast.exitCurve == .crossfade(duration: 0.16))
    }

    @Test("Global bounce cap (<= 0.35), repeating period (>= 2.0 s), and zero peer-tab slide hold across all states")
    func globalMotionCapsAlwaysHold() {
        for token in MotionToken.allCases {
            for hour in 0..<24 {
                for reduceMotion in [false, true] {
                    let resolved = MotionResolver.resolve(token, reduceMotion: reduceMotion, hour: hour)
                    let curves = [resolved.curve, resolved.exitCurve, resolved.tabPillCurve].compactMap { $0 }
                    for curve in curves {
                        if let bounce = curve.springBounce {
                            #expect(bounce >= 0 && bounce <= MotionResolver.maxAllowedBounce)
                        }
                    }
                    if let period = resolved.repeatingPeriodSeconds {
                        #expect(period >= MotionResolver.minRepeatingPeriodSeconds)
                    }
                    #expect(resolved.contentOffsetPoints == 0.0)
                    #expect(resolved.celebrateTotalMaxSeconds <= 0.7)
                }
            }
        }
    }

    @Test("Tab content transition uses asymmetric Day/Night fade and 160 ms Reduce Motion crossfade")
    func tabContentTransitionPreventsDoubleExposure() {
        let day = MotionResolver.resolveTabContentTransition(reduceMotion: false, hour: 12)
        #expect(day.isAsymmetric)
        #expect(day.outgoingDurationSeconds == 0.07)
        #expect(day.incomingDurationSeconds == 0.11)
        #expect(day.incomingDelaySeconds == 0.05)
        #expect(abs(day.totalDurationSeconds - 0.16) < 0.0001)
        #expect(day.outgoingDurationSeconds < day.incomingDurationSeconds)
        #expect(day.outgoingDurationSeconds <= day.incomingDelaySeconds + 0.02 + 1e-9)

        let twoAM = FixedClock(now: date(hour: 2, minute: 0), timeZone: belgrade)
        let night = MotionResolver.resolveTabContentTransition(reduceMotion: false, clock: twoAM)
        #expect(night.isAsymmetric)
        #expect(night.outgoingDurationSeconds == 0.08)
        #expect(night.incomingDurationSeconds == 0.12)
        #expect(night.incomingDelaySeconds == 0.06)
        #expect(abs(night.totalDurationSeconds - 0.18) < 0.0001)
        #expect(night.outgoingDurationSeconds < night.incomingDurationSeconds)
        #expect(night.outgoingDurationSeconds <= night.incomingDelaySeconds + 0.02 + 1e-9)

        let reduced = MotionResolver.resolveTabContentTransition(reduceMotion: true, clock: twoAM)
        #expect(!reduced.isAsymmetric)
        #expect(reduced.outgoingDurationSeconds == 0.16)
        #expect(reduced.incomingDurationSeconds == 0.16)
        #expect(reduced.incomingDelaySeconds == 0.0)
        #expect(abs(reduced.totalDurationSeconds - 0.16) < 0.0001)
    }

    @Test("Tab content transition non-overlap invariants hold across all 24 hours")
    func tabContentTransitionAllHours() {
        for hour in 0..<24 {
            let spec = MotionResolver.resolveTabContentTransition(reduceMotion: false, hour: hour)
            #expect(spec.isAsymmetric)
            #expect(spec.outgoingDurationSeconds < spec.incomingDurationSeconds)
            #expect(spec.outgoingDurationSeconds <= spec.incomingDelaySeconds + 0.02 + 1e-9)

            let reduced = MotionResolver.resolveTabContentTransition(reduceMotion: true, hour: hour)
            #expect(!reduced.isAsymmetric)
            #expect(reduced.incomingDelaySeconds == 0.0)
            #expect(abs(reduced.totalDurationSeconds - 0.16) < 0.0001)
        }
    }
}
