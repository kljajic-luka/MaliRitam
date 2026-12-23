import Foundation

/// What one new bottle did to the usual amount, so Undo of that bottle can take it back (`FD #30`).
/// Lives in memory only, for as long as its pill can be tapped.
public struct UsualBottleChange: Equatable, Sendable {
    public let eventID: UUID
    /// `nil`: no usual amount was known before this bottle.
    public let previousMl: Double?
    public let recordedMl: Double

    /// `nil` when the bottle had the usual amount already, so there is nothing to take back.
    public init?(eventID: UUID, volumeMl: Double, preferences: UserPreferences) {
        let recorded = UserPreferences.clampedBottleVolumeMl(volumeMl)
        guard preferences.lastBottleVolumeMl != recorded else { return nil }
        self.eventID = eventID
        self.previousMl = preferences.lastBottleVolumeMl
        self.recordedMl = recorded
    }

    public func apply(to preferences: inout UserPreferences) {
        preferences.lastBottleVolumeMl = recordedMl
    }

    /// Brings the earlier amount back, but only while the usual amount is still the one this bottle set.
    public func revert(in preferences: inout UserPreferences) {
        guard preferences.lastBottleVolumeMl == recordedMl else { return }
        preferences.lastBottleVolumeMl = previousMl
    }
}
