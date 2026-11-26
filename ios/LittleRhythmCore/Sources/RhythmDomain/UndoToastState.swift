import Foundation

/// Pure state machine for the ADR-025 coalescing, pauseable floating Undo toast.
public struct UndoToastState: Equatable, Sendable {
    public static let standardDurationSeconds: Double = 4.5
    public static let accessibleDurationSeconds: Double = 9.0
    public static let rapidUndoWindowSeconds: Double = 8.0

    public private(set) var latestTargetId: UUID
    public private(set) var coalescedCount: Int
    public private(set) var pulseRevision: Int
    public private(set) var isPaused: Bool
    public private(set) var remainingSeconds: Double
    public private(set) var presentedAtUtc: Date
    private var countdownAnchorUtc: Date

    public init(
        latestTargetId: UUID, coalescedCount: Int = 1, pulseRevision: Int = 1,
        isPaused: Bool = false, remainingSeconds: Double = standardDurationSeconds, presentedAtUtc: Date
    ) {
        self.latestTargetId = latestTargetId
        self.coalescedCount = max(1, coalescedCount)
        self.pulseRevision = max(1, pulseRevision)
        self.isPaused = isPaused
        self.remainingSeconds = max(0, remainingSeconds)
        self.presentedAtUtc = presentedAtUtc
        self.countdownAnchorUtc = presentedAtUtc
    }

    public static func timeoutSeconds(isVoiceOverOrAX: Bool) -> Double {
        isVoiceOverOrAX ? accessibleDurationSeconds : standardDurationSeconds
    }

    public static func present(
        existing: UndoToastState?, targetId: UUID, now: Date, isVoiceOverOrAX: Bool
    ) -> UndoToastState {
        UndoToastState(
            latestTargetId: targetId,
            coalescedCount: (existing?.coalescedCount ?? 0) + 1,
            pulseRevision: (existing?.pulseRevision ?? 0) + 1,
            isPaused: false,
            remainingSeconds: timeoutSeconds(isVoiceOverOrAX: isVoiceOverOrAX),
            presentedAtUtc: now
        )
    }

    public mutating func pause(at now: Date) {
        guard !isPaused else { return }
        remainingSeconds = max(0, remainingSeconds - max(0, now.timeIntervalSince(countdownAnchorUtc)))
        isPaused = true
    }

    @discardableResult
    public mutating func resume(at now: Date) -> Double {
        if isPaused {
            isPaused = false
            countdownAnchorUtc = now
        }
        return remainingSeconds
    }

    public func isRapidUndo(at now: Date) -> Bool {
        let elapsed = now.timeIntervalSince(presentedAtUtc)
        return elapsed >= 0 && elapsed < Self.rapidUndoWindowSeconds
    }
}
