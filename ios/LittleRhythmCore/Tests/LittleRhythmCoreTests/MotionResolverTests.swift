import Foundation
import Testing

@testable import LittleRhythmCore

@Suite("Calm Premium Motion Resolver (ADR-024)")
struct MotionResolverTests {
    private let belgrade = TimeZone(identifier: "Europe/Belgrade") ?? .gmt

    private func date(hour: Int, minute: Int = 0) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = belgrade
        let comps = DateComponents(year: 2026, month: 11, day: 25, hour: hour, minute: minute)
        return calendar.date(from: comps) ?? Date(timeIntervalSince1970: 0)
    }

    @Test("Daytime tokens match exact ADR-025 v4 Kowalski curves and parameters")
    func daytimeTokensMatchADR025() {
        let press = MotionResolver.resolve(.press, reduceMotion: false, hour: 12)
        #expect(press.curve == .easeOut(duration: 0.08))
        #expect(press.scaleOnPress == 0.97 && press.opacityOnPress == 1.0)
        let select = MotionResolver.resolve(.select, reduceMotion: false, hour: 12)
        #expect(select.curve == .spring(duration: 0.22, bounce: 0.0))
        let tab = MotionResolver.resolve(.tab, reduceMotion: false, hour: 12)
        #expect(tab.curve == .spring(duration: 0.42, bounce: 0.22))
        #expect(tab.contentOffsetPoints == 28.0 && tab.allowsSymbolBounce)
        let appear = MotionResolver.resolve(.appear, reduceMotion: false, hour: 12)
        #expect(appear.curve == .spring(duration: 0.42, bounce: 0.18))
        #expect(appear.staggerStepSeconds == 0.04 && appear.maxStaggeredItems == 5)
        #expect(abs(appear.staggerDelay(forIndex: 3) - 0.12) < 0.0001)
        #expect(abs(appear.staggerDelay(forIndex: 9) - 0.16) < 0.0001)
        let celebrate = MotionResolver.resolve(.celebrate, reduceMotion: false, hour: 12)
        #expect(celebrate.curve == .spring(duration: 0.35, bounce: 0.22))
        #expect(celebrate.celebrateTotalMaxSeconds == 0.7 && celebrate.allowsSymbolReplace)
        #expect(celebrate.celebrateKeyframeScales == [1.0, 1.12, 0.98, 1.0])
        let number = MotionResolver.resolve(.number, reduceMotion: false, hour: 12)
        #expect(number.curve == .spring(duration: 0.28, bounce: 0.0) && number.allowsNumericTransition)
        let draw = MotionResolver.resolve(.draw, reduceMotion: false, hour: 12)
        #expect(draw.curve == .easeOut(duration: 0.7) && draw.staggerStepSeconds == 0.03)
        let idle = MotionResolver.resolve(.idle, reduceMotion: false, hour: 12)
        #expect(idle.curve == .easeInOut(duration: 3.2) && idle.allowsIdleBreathe && idle.allowsIdleBlink)
        #expect(idle.idleBreatheMaxScale == 1.02)
        let timer = MotionResolver.resolve(.timerActive, reduceMotion: false, hour: 12)
        #expect(timer.curve == .easeInOut(duration: 2.4) && timer.timerActiveMinOpacity == 0.75)
    }

    @Test("Reduce Motion uses exact 160 ms crossfades and suppresses bounce")
    func reduceMotionFallbacks() {
        let press = MotionResolver.resolve(.press, reduceMotion: true, hour: 12)
        #expect(press.curve == .none && press.scaleOnPress == 1.0 && press.opacityOnPress == 0.85)
        #expect(MotionResolver.resolve(.select, reduceMotion: true, hour: 12).curve == .crossfade(duration: 0.16))
        let tab = MotionResolver.resolve(.tab, reduceMotion: true, hour: 12)
        #expect(tab.curve == .crossfade(duration: 0.16) && tab.contentOffsetPoints == 0 && !tab.allowsSymbolBounce)
        let appear = MotionResolver.resolve(.appear, reduceMotion: true, hour: 12)
        #expect(appear.curve == .crossfade(duration: 0.16) && appear.staggerStepSeconds == 0)
        let celebrate = MotionResolver.resolve(.celebrate, reduceMotion: true, hour: 12)
        #expect(celebrate.curve == .crossfade(duration: 0.16) && !celebrate.allowsSymbolReplace)
        #expect(celebrate.celebrateKeyframeScales == [1.0])
        let number = MotionResolver.resolve(.number, reduceMotion: true, hour: 12)
        #expect(number.curve == .none && !number.allowsNumericTransition)
        let draw = MotionResolver.resolve(.draw, reduceMotion: true, hour: 12)
        #expect(draw.curve == .none && draw.staggerStepSeconds == 0)
        let idle = MotionResolver.resolve(.idle, reduceMotion: true, hour: 12)
        #expect(idle.curve == .none && !idle.allowsIdleBreathe && !idle.allowsIdleBlink)
        let timer = MotionResolver.resolve(.timerActive, reduceMotion: true, hour: 12)
        #expect(timer.curve == .none && timer.timerActiveMinOpacity == 1.0)
    }

    @Test("Night Calm (21:00-07:00) halves bounce and disables idle breathe and appear stagger")
    func nightCalmBoundariesAndDamping() {
        #expect(!MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 20, minute: 59), timeZone: belgrade)))
        #expect(MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 21, minute: 0), timeZone: belgrade)))
        #expect(MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 6, minute: 59), timeZone: belgrade)))
        #expect(!MotionResolver.isNightCalm(clock: FixedClock(now: date(hour: 7, minute: 0), timeZone: belgrade)))

        let twoAM = FixedClock(now: date(hour: 2, minute: 0), timeZone: belgrade)
        let tab = MotionResolver.resolve(.tab, reduceMotion: false, clock: twoAM)
        #expect(tab.isNightCalm && tab.curve == .spring(duration: 0.42, bounce: 0.11))
        let celebrate = MotionResolver.resolve(.celebrate, reduceMotion: false, clock: twoAM)
        #expect(celebrate.curve == .spring(duration: 0.35, bounce: 0.11))
        let appear = MotionResolver.resolve(.appear, reduceMotion: false, clock: twoAM)
        #expect(appear.curve == .spring(duration: 0.42, bounce: 0.09) && appear.staggerStepSeconds == 0)
        let idle = MotionResolver.resolve(.idle, reduceMotion: false, clock: twoAM)
        #expect(idle.curve == .none && !idle.allowsIdleBreathe && idle.allowsIdleBlink)
        #expect(idle.repeatingPeriodSeconds == nil)
    }

    @Test("Toast motion spec resolves asymmetric enter/exit, Reduce Motion, and rubber-band thresholds")
    func toastMotionSpecAndRubberBand() {
        let dayToast = MotionResolver.resolveToast(reduceMotion: false, hour: 12)
        #expect(dayToast.entryDelaySeconds == 0.11)
        #expect(dayToast.enterCurve == .spring(duration: 0.35, bounce: 0.16))
        #expect(dayToast.exitCurve == .easeOut(duration: 0.18))
        #expect(dayToast.flickExitCurve == .spring(duration: 0.22, bounce: 0.0))
        #expect(dayToast.snapBackCurve == .spring(duration: 0.25, bounce: 0.15))
        #expect(dayToast.enterOffsetY == 28.0 && dayToast.enterScale == 0.94)
        #expect(!dayToast.shouldDismissOnDragEnd(translationY: 23.9, velocityY: 110.0))
        #expect(dayToast.shouldDismissOnDragEnd(translationY: 24.0, velocityY: 0))
        #expect(dayToast.shouldDismissOnDragEnd(translationY: 10.0, velocityY: 110.1))
        #expect(dayToast.rubberBandOffset(forRawDragY: 15.0) == 15.0)
        let upward = dayToast.rubberBandOffset(forRawDragY: -100.0)
        #expect(upward < 0 && upward > -60.0)

        let rmToast = MotionResolver.resolveToast(reduceMotion: true, hour: 12)
        #expect(rmToast.entryDelaySeconds == 0 && rmToast.enterOffsetY == 0 && rmToast.enterScale == 1.0)
        #expect(rmToast.enterCurve == .crossfade(duration: 0.16) && rmToast.exitCurve == .crossfade(duration: 0.16))
    }

    @Test("Global ADR-025 bounce cap (<= 0.35) and repeating period (>= 2.0 s) hold across all states")
    func globalMotionCapsAlwaysHold() {
        for token in MotionToken.allCases {
            for hour in 0..<24 {
                for reduceMotion in [false, true] {
                    let resolved = MotionResolver.resolve(token, reduceMotion: reduceMotion, hour: hour)
                    if let bounce = resolved.springBounce {
                        #expect(bounce >= 0 && bounce <= MotionResolver.maxAllowedBounce)
                    }
                    if let period = resolved.repeatingPeriodSeconds {
                        #expect(period >= MotionResolver.minRepeatingPeriodSeconds)
                    }
                    #expect(resolved.celebrateTotalMaxSeconds <= 0.7)
                }
            }
        }
    }
}
