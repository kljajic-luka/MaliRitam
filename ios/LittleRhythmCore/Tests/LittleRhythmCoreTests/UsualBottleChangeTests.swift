import Foundation
import LittleRhythmCore
import Testing

@Suite("Undo of a new bottle takes the usual amount back (FD #30)")
struct UsualBottleChangeTests {
    @Test("The amount from before comes back, also when there was none", arguments: [nil, 120.0])
    func revertRestoresThePreviousAmount(previous: Double?) throws {
        var preferences = UserPreferences(lastBottleVolumeMl: previous)
        let change = try #require(UsualBottleChange(eventID: UUID(), volumeMl: 95, preferences: preferences))
        change.apply(to: &preferences)
        #expect(preferences.lastBottleVolumeMl == 95)
        change.revert(in: &preferences)
        #expect(preferences.lastBottleVolumeMl == previous)
    }

    @Test("A newer amount is never overwritten")
    func revertKeepsANewerAmount() throws {
        var preferences = UserPreferences(lastBottleVolumeMl: 120)
        let change = try #require(UsualBottleChange(eventID: UUID(), volumeMl: 95, preferences: preferences))
        change.apply(to: &preferences)
        preferences.lastBottleVolumeMl = 150
        change.revert(in: &preferences)
        #expect(preferences.lastBottleVolumeMl == 150)
    }

    @Test("A bottle with the usual amount changes nothing, so there is nothing to take back")
    func sameAmountIsNoChange() {
        #expect(UsualBottleChange(eventID: UUID(), volumeMl: 120, preferences: .init(lastBottleVolumeMl: 120)) == nil)
        #expect(UsualBottleChange(eventID: UUID(), volumeMl: 500, preferences: .init(lastBottleVolumeMl: 350)) == nil)
    }

    @Test("An amount outside the limits is still recognised as the one this bottle set")
    func clampedAmountReverts() throws {
        var preferences = UserPreferences(lastBottleVolumeMl: 120)
        let change = try #require(UsualBottleChange(eventID: UUID(), volumeMl: 5, preferences: preferences))
        change.apply(to: &preferences)
        #expect(preferences.lastBottleVolumeMl == 10)
        change.revert(in: &preferences)
        #expect(preferences.lastBottleVolumeMl == 120)
    }
}
