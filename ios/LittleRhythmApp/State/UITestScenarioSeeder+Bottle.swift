#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
import Foundation
import LittleRhythmCore

/// The records of the D01 bottle study: formula feeding, the usual amount 120 ml and one bottle of 120 ml
/// logged 2 h 50 min ago (`FD #32`, Q11). Compiled only in `Debug` and `BetaSynthetic`, like the seeder itself.
extension UITestScenarioSeeder {
    /// `home-bottle`, with `-dark`, `-en` and `-oz` in any mix. `nil` for every other scenario.
    static func seedBottle(
        scenario: String, repository: any EventRepository & CareRepository, clock: any Clock
    ) async throws -> SeedOutcome? {
        guard scenario.hasPrefix("home-bottle") else { return nil }
        let babyId = BabyProfile.defaultBabyId
        let created = clock.now.addingTimeInterval(-42 * 86_400)
        let fedAt = clock.now.addingTimeInterval(-170 * 60)
        try await repository.replaceAllDataAtomically(
            babies: [
                BabyProfile(
                    id: babyId, feedingMode: .formula, volumeUnit: scenario.contains("-oz") ? .oz : .ml,
                    createdAtUtc: created, updatedAtUtc: created)
            ],
            events: [
                BabyEvent(
                    id: UUID(), babyId: babyId, occurredAtUtc: fedAt, enteredTimeZoneId: clock.timeZone.identifier,
                    enteredUtcOffsetSeconds: clock.timeZone.secondsFromGMT(for: fedAt),
                    payload: .feed(FeedDetails(method: .bottle, volumeMl: 120)), createdAtUtc: fedAt,
                    updatedAtUtc: fedAt)
            ],
            careItems: [], careEntries: [],
            preferences: UserPreferences(
                hasCompletedOnboarding: true,
                themePreference: scenario.contains("-dark") ? .night : .day,
                preferredLocale: scenario.contains("-en") ? .en : .srLatn,
                activeBabyId: babyId,
                lastBottleVolumeMl: 120))
        return SeedOutcome(initialTab: .home, initialUndoBanner: nil)
    }
}
#endif
