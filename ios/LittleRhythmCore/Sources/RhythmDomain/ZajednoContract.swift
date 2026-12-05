import Foundation

/// Frozen Zajedno contract shared by the sync lane and the experience lane.
/// Spec: docs/design/2026-12-05-zajedno-handoff-and-weekly-change-spec.md §8.1. Change only with Product Owner approval.
public enum ZajednoUnavailableReason: String, Equatable, Sendable {
    case noICloudAccount
    case restricted
    case temporarilyUnavailable
}

public struct ZajednoParticipant: Equatable, Hashable, Identifiable, Sendable {
    /// Equals the participant's `installDeviceId`, which new events store as `origin_device_id`.
    public let id: String
    public let displayName: String
    public let isCurrentDevice: Bool

    public init(id: String, displayName: String, isCurrentDevice: Bool) {
        self.id = id
        self.displayName = displayName
        self.isCurrentDevice = isCurrentDevice
    }
}

public struct ZajednoShareSummary: Equatable, Sendable {
    public let participants: [ZajednoParticipant]
    public let isOwner: Bool
    public let lastSyncedAtUtc: Date?

    public init(participants: [ZajednoParticipant], isOwner: Bool, lastSyncedAtUtc: Date?) {
        self.participants = participants
        self.isOwner = isOwner
        self.lastSyncedAtUtc = lastSyncedAtUtc
    }
}

public enum ZajednoState: Equatable, Sendable {
    /// Dormant: zero CloudKit calls (default for every install).
    case off
    case unavailable(ZajednoUnavailableReason)
    /// Enabled, no partner has accepted yet.
    case waitingForPartner
    case sharing(ZajednoShareSummary)
}

public struct ZajednoHug: Equatable, Identifiable, Sendable {
    public let id: UUID
    public let fromParticipantId: String
    public let sentAtUtc: Date
    public let seenAtUtc: Date?

    public init(id: UUID, fromParticipantId: String, sentAtUtc: Date, seenAtUtc: Date?) {
        self.id = id
        self.fromParticipantId = fromParticipantId
        self.sentAtUtc = sentAtUtc
        self.seenAtUtc = seenAtUtc
    }
}

/// A change that arrived from the other phone and is already saved locally.
public enum ZajednoRemoteChange: Equatable, Sendable {
    case sleepStarted(startedAtUtc: Date, byParticipantId: String?)
    case sleepEnded(endedAtUtc: Date, durationSec: Int, byParticipantId: String?)
    case feedEnded(endedAtUtc: Date, byParticipantId: String?)
    case diaperLogged(occurredAtUtc: Date, byParticipantId: String?)
    case hugReceived(ZajednoHug)
    /// D10: two running timers of the same kind merged; the earliest start was kept.
    case timerMerged(kind: ZajednoTimerKind, keptStartedAtUtc: Date)
    /// Any other history change (edits, deletes, tummy time): refresh views, never alert.
    case historyChanged
}

public enum ZajednoTimerKind: String, Equatable, Sendable {
    case sleep
    case feed
}

public protocol ZajednoSyncing: Sendable {
    func currentState() async -> ZajednoState
    func stateUpdates() -> AsyncStream<ZajednoState>
    func remoteChanges() -> AsyncStream<ZajednoRemoteChange>
    /// Turns sharing on for this phone (owner side). Never called automatically.
    func enable() async throws
    func setDisplayName(_ name: String) async throws
    func sendHug() async throws
    func unseenHugs() async -> [ZajednoHug]
    func markHugsSeen(through: Date) async throws
    /// D14: stops sharing; never deletes a local row on either phone.
    func stopSharing() async throws
}
