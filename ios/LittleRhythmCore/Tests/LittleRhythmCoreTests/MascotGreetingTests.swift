import Foundation
import Testing

@testable import RhythmDomain

@Suite("Daytime greeting on Home")
struct MascotGreetingTests {
    @Test("The first open of a day stretches, a later one blinks")
    func oneStretchADay() {
        #expect(MascotGreeting.onOpen(dayKey: "2026-11-27", lastGreetingDayKey: "") == .stretch)
        #expect(MascotGreeting.onOpen(dayKey: "2026-11-27", lastGreetingDayKey: "2026-11-27") == .blink)
        #expect(MascotGreeting.onOpen(dayKey: "2026-11-28", lastGreetingDayKey: "2026-11-27") == .stretch)
    }

    @Test("Night, Reduce Motion, Low Power Mode, a hidden app, a timer or a sheet keep Home quiet")
    func quietWhenSomethingHasPriority() {
        let day = MascotConditions(isNightCalm: false, reduceMotion: false)
        #expect(MascotGreeting.isAllowed(day))
        let blockers: [WritableKeyPath<MascotConditions, Bool>] = [
            \.isNightCalm, \.reduceMotion, \.isLowPower, \.suppressContinuous,
        ]
        for blocker in blockers {
            var conditions = day
            conditions[keyPath: blocker] = true
            #expect(!MascotGreeting.isAllowed(conditions))
        }
        #expect(!MascotGreeting.isAllowed(MascotConditions(isNightCalm: false, reduceMotion: false, isVisible: false)))
    }

    @Test("The stretch rises once from the curl to the seated pose, and the eyes close only once on return")
    func hedgehogFrames() {
        let stretch = stride(from: 0, through: 3.32, by: 0.01).map { MascotGreeting.stretch.hedgehogFrame(at: $0) }
        #expect(stretch.first == 0 && stretch.last == MascotGreeting.lastFrame)
        #expect(zip(stretch, stretch.dropFirst()).allSatisfy { $0 <= $1 })
        #expect(!stretch.contains(35), "picture 35 closes the eyes again")
        let blink = stride(from: 0, through: 0.68, by: 0.01).map { MascotGreeting.blink.hedgehogFrame(at: $0) }
        #expect(blink.first == 36 && blink.min() == 35 && blink.last == 36)
        #expect(zip(blink, blink.dropFirst()).filter { $0 == 36 && $1 == 35 }.count == 1)
    }

    @Test("The petal lands before the rings spread, and nothing is left to draw at the end")
    func petalAndRingsEnd() throws {
        let landing = try #require(MascotGreeting.stretch.petalFall(at: 2.4))
        #expect(landing > 0.98 && MascotGreeting.stretch.rings(at: 2.35).isEmpty)
        #expect(MascotGreeting.stretch.rings(at: 2.7).count == 2 && MascotGreeting.ripple.rings(at: 0.3).count == 2)
        for greeting in [MascotGreeting.stretch, .blink, .ripple] {
            let end = greeting.durationSeconds
            #expect(greeting.petalFall(at: end) == nil && greeting.rings(at: end).isEmpty)
            #expect(greeting.hedgehogFrame(at: end) == MascotGreeting.lastFrame)
        }
        #expect(MascotGreeting.ripple.petalFall(at: 1) == nil && MascotGreeting.blink.rings(at: 0.3).isEmpty)
    }
}
