import Foundation

/// Opt-in per-event-type partner alerts (`D5`, Spec §2.2).
/// Every toggle defaults to `false`; hugs never alert (`D19`), and alerts never use elapsed timers (`D5`).
public struct ZajednoAlertPreferences: Equatable, Codable, Sendable {
    public var sleepStarted: Bool
    public var sleepEnded: Bool
    public var feedEnded: Bool
    public var diaperLogged: Bool

    public var anyEnabled: Bool { sleepStarted || sleepEnded || feedEnded || diaperLogged }

    public init(
        sleepStarted: Bool = false,
        sleepEnded: Bool = false,
        feedEnded: Bool = false,
        diaperLogged: Bool = false
    ) {
        self.sleepStarted = sleepStarted
        self.sleepEnded = sleepEnded
        self.feedEnded = feedEnded
        self.diaperLogged = diaperLogged
    }

    private enum CodingKeys: String, CodingKey {
        case sleepStarted
        case sleepEnded
        case feedEnded
        case diaperLogged
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.sleepStarted = try container.decodeIfPresent(Bool.self, forKey: .sleepStarted) ?? false
        self.sleepEnded = try container.decodeIfPresent(Bool.self, forKey: .sleepEnded) ?? false
        self.feedEnded = try container.decodeIfPresent(Bool.self, forKey: .feedEnded) ?? false
        self.diaperLogged = try container.decodeIfPresent(Bool.self, forKey: .diaperLogged) ?? false
    }
}

public enum ZajednoAlertKind: String, Equatable, Sendable {
    case sleepStarted
    case sleepEnded
    case feedEnded
    case diaperLogged
}

public struct ZajednoAlertDecision: Equatable, Sendable {
    public let kind: ZajednoAlertKind
    public let occurredAtUtc: Date
    public let durationSeconds: Int?

    public init(kind: ZajednoAlertKind, occurredAtUtc: Date, durationSeconds: Int? = nil) {
        self.kind = kind
        self.occurredAtUtc = occurredAtUtc
        self.durationSeconds = durationSeconds
    }
}

/// Pure policy determining whether an incoming partner change should post a quiet `.passive` local notification.
public enum ZajednoAlertPolicy {
    public static func decision(
        for change: ZajednoRemoteChange,
        preferences: ZajednoAlertPreferences,
        currentDeviceId: String?,
        state: ZajednoState
    ) -> ZajednoAlertDecision? {
        guard case .sharing(let summary) = state else {
            return nil
        }

        let currentParticipantId = summary.participants.first(where: \.isCurrentDevice)?.id

        switch change {
        case .sleepStarted(let startedAtUtc, let byParticipantId):
            guard preferences.sleepStarted,
                !isCurrentDevice(
                    byParticipantId: byParticipantId,
                    currentDeviceId: currentDeviceId,
                    currentParticipantId: currentParticipantId
                )
            else { return nil }
            return ZajednoAlertDecision(kind: .sleepStarted, occurredAtUtc: startedAtUtc)

        case .sleepEnded(let endedAtUtc, let durationSec, let byParticipantId):
            guard preferences.sleepEnded,
                !isCurrentDevice(
                    byParticipantId: byParticipantId,
                    currentDeviceId: currentDeviceId,
                    currentParticipantId: currentParticipantId
                )
            else { return nil }
            return ZajednoAlertDecision(
                kind: .sleepEnded,
                occurredAtUtc: endedAtUtc,
                durationSeconds: max(0, durationSec)
            )

        case .feedEnded(let endedAtUtc, let byParticipantId):
            guard preferences.feedEnded,
                !isCurrentDevice(
                    byParticipantId: byParticipantId,
                    currentDeviceId: currentDeviceId,
                    currentParticipantId: currentParticipantId
                )
            else { return nil }
            return ZajednoAlertDecision(kind: .feedEnded, occurredAtUtc: endedAtUtc)

        case .diaperLogged(let occurredAtUtc, let byParticipantId):
            guard preferences.diaperLogged,
                !isCurrentDevice(
                    byParticipantId: byParticipantId,
                    currentDeviceId: currentDeviceId,
                    currentParticipantId: currentParticipantId
                )
            else { return nil }
            return ZajednoAlertDecision(kind: .diaperLogged, occurredAtUtc: occurredAtUtc)

        case .hugReceived, .timerMerged, .historyChanged:
            return nil
        }
    }

    private static func isCurrentDevice(
        byParticipantId: String?,
        currentDeviceId: String?,
        currentParticipantId: String?
    ) -> Bool {
        guard let byParticipantId else { return false }
        if let currentDeviceId, byParticipantId == currentDeviceId {
            return true
        }
        if let currentParticipantId, byParticipantId == currentParticipantId {
            return true
        }
        return false
    }
}
