import Foundation

public enum ZajednoDisplayName {
    public static let maxLength = 32

    public static func sanitized(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(maxLength))
    }
}

public struct ZajednoTimerConflictNotice: Equatable, Identifiable, Sendable {
    public let id: String
    public let kind: ZajednoTimerKind
    public let keptStartedAtUtc: Date

    public init(kind: ZajednoTimerKind, keptStartedAtUtc: Date) {
        self.id = "\(kind.rawValue)-\(Int(keptStartedAtUtc.timeIntervalSince1970))"
        self.kind = kind
        self.keptStartedAtUtc = keptStartedAtUtc
    }
}

public struct ZajednoIncomingHugSummary: Equatable, Identifiable, Sendable {
    public let hug: ZajednoHug
    public let senderDisplayName: String?

    public var id: UUID { hug.id }

    public init(hug: ZajednoHug, senderDisplayName: String?) {
        self.hug = hug
        self.senderDisplayName = senderDisplayName
    }
}

/// Pure presentation helpers for Zajedno author lines, hugs, and connected participants (D9, D10, D19).
public enum ZajednoPresentation {
    public static func formatClock24(_ date: Date, in timeZone: TimeZone) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let comps = calendar.dateComponents([.hour, .minute], from: date)
        return String(format: "%02d:%02d", comps.hour ?? 0, comps.minute ?? 0)
    }

    /// Quiet author line ("Marko · 02:41") shown only when sharing with at least two participants.
    public static func authorLine(
        for event: BabyEvent,
        state: ZajednoState,
        timeZone: TimeZone
    ) -> String? {
        guard case .sharing(let summary) = state, summary.participants.count >= 2 else {
            return nil
        }
        guard let originId = event.originDeviceId,
            let participant = summary.participants.first(where: { $0.id == originId })
        else {
            return nil
        }
        let cleanName = ZajednoDisplayName.sanitized(participant.displayName)
        guard !cleanName.isEmpty else {
            return nil
        }
        let clock = formatClock24(event.occurredAtUtc, in: timeZone)
        return "\(cleanName) · \(clock)"
    }

    public static func latestUnseenIncomingHug(
        hugs: [ZajednoHug],
        state: ZajednoState
    ) -> ZajednoIncomingHugSummary? {
        guard case .sharing(let summary) = state else {
            return nil
        }
        let currentId = summary.participants.first(where: \.isCurrentDevice)?.id
        let incoming = hugs.filter { hug in
            hug.seenAtUtc == nil && hug.fromParticipantId != currentId
        }
        guard
            let latest = incoming.max(by: { lhs, rhs in
                if lhs.sentAtUtc != rhs.sentAtUtc {
                    return lhs.sentAtUtc < rhs.sentAtUtc
                }
                return lhs.id.uuidString < rhs.id.uuidString
            })
        else {
            return nil
        }
        let rawSenderName = summary.participants.first(where: { $0.id == latest.fromParticipantId })?.displayName
        let cleanSenderName = rawSenderName.map(ZajednoDisplayName.sanitized)
        let senderName = (cleanSenderName?.isEmpty == false) ? cleanSenderName : nil
        return ZajednoIncomingHugSummary(hug: latest, senderDisplayName: senderName)
    }

    public static func currentParticipantName(in state: ZajednoState) -> String? {
        guard case .sharing(let summary) = state,
            let current = summary.participants.first(where: \.isCurrentDevice)
        else {
            return nil
        }
        let clean = ZajednoDisplayName.sanitized(current.displayName)
        return clean.isEmpty ? nil : clean
    }

    public static func partnerParticipant(in state: ZajednoState) -> ZajednoParticipant? {
        guard case .sharing(let summary) = state else {
            return nil
        }
        return summary.participants.first(where: { !$0.isCurrentDevice })
    }
}
