import Foundation

public enum ZajednoFakeError: Error, Equatable, Sendable {
    case unavailable
    case simulatedFailure
}

/// Dormant single-phone implementation until CloudKit sync is wired: zero network activity.
public struct ZajednoDormantSync: ZajednoSyncing, Sendable {
    public init() {}

    public func currentState() async -> ZajednoState {
        .off
    }

    public func stateUpdates() -> AsyncStream<ZajednoState> {
        AsyncStream { continuation in
            continuation.yield(.off)
            continuation.finish()
        }
    }

    public func remoteChanges() -> AsyncStream<ZajednoRemoteChange> {
        AsyncStream { continuation in
            continuation.finish()
        }
    }

    public func enable() async throws {
        throw ZajednoFakeError.unavailable
    }

    public func setDisplayName(_ name: String) async throws {}

    public func sendHug() async throws {
        throw ZajednoFakeError.unavailable
    }

    public func unseenHugs() async -> [ZajednoHug] {
        []
    }

    public func markHugsSeen(through: Date) async throws {}

    public func stopSharing() async throws {}
}

/// In-memory `ZajednoSyncing` implementation for unit tests, SwiftUI previews, and UI tests.
public actor ZajednoFakeSync: ZajednoSyncing {
    private var state: ZajednoState
    private var hugs: [ZajednoHug]
    private var currentDeviceId: String
    private var currentDisplayName: String
    private var injectedError: ZajednoFakeError?
    private let clockNow: @Sendable () -> Date

    private var stateContinuations: [UUID: AsyncStream<ZajednoState>.Continuation] = [:]
    private var changeContinuations: [UUID: AsyncStream<ZajednoRemoteChange>.Continuation] = [:]

    public private(set) var enableCallCount: Int = 0
    public private(set) var sendHugCallCount: Int = 0
    public private(set) var stopSharingCallCount: Int = 0
    public private(set) var lastSetDisplayName: String?
    public private(set) var lastMarkedSeenThrough: Date?

    public init(
        initialState: ZajednoState = .off,
        initialHugs: [ZajednoHug] = [],
        currentDeviceId: String = "local-device",
        currentDisplayName: String = "",
        clockNow: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.state = initialState
        self.hugs = initialHugs
        self.currentDeviceId = currentDeviceId
        self.currentDisplayName = ZajednoDisplayName.sanitized(currentDisplayName)
        self.clockNow = clockNow
    }

    public func currentState() async -> ZajednoState {
        state
    }

    public nonisolated func stateUpdates() -> AsyncStream<ZajednoState> {
        AsyncStream { continuation in
            let id = UUID()
            Task { [weak self] in
                await self?.registerStateContinuation(id: id, continuation: continuation)
            }
            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeStateContinuation(id: id) }
            }
        }
    }

    public nonisolated func remoteChanges() -> AsyncStream<ZajednoRemoteChange> {
        AsyncStream { continuation in
            let id = UUID()
            Task { [weak self] in
                await self?.registerChangeContinuation(id: id, continuation: continuation)
            }
            continuation.onTermination = { @Sendable [weak self] _ in
                Task { await self?.removeChangeContinuation(id: id) }
            }
        }
    }

    public func enable() async throws {
        if let injectedError {
            throw injectedError
        }
        enableCallCount += 1
        switch state {
        case .off, .unavailable:
            state = .waitingForPartner
            broadcastState(state)
        case .waitingForPartner, .sharing:
            broadcastState(state)
        }
    }

    public func setDisplayName(_ name: String) async throws {
        if let injectedError {
            throw injectedError
        }
        let sanitized = ZajednoDisplayName.sanitized(name)
        lastSetDisplayName = sanitized
        currentDisplayName = sanitized

        if case .sharing(let summary) = state {
            let updatedParticipants = summary.participants.map { participant -> ZajednoParticipant in
                guard participant.isCurrentDevice else { return participant }
                return ZajednoParticipant(
                    id: participant.id,
                    displayName: sanitized,
                    isCurrentDevice: true
                )
            }
            state = .sharing(
                ZajednoShareSummary(
                    participants: updatedParticipants,
                    isOwner: summary.isOwner,
                    lastSyncedAtUtc: summary.lastSyncedAtUtc
                )
            )
            broadcastState(state)
        }
    }

    public func sendHug() async throws {
        if let injectedError {
            throw injectedError
        }
        guard case .sharing = state else {
            throw ZajednoFakeError.unavailable
        }
        sendHugCallCount += 1
    }

    public func unseenHugs() async -> [ZajednoHug] {
        hugs.filter { $0.seenAtUtc == nil }
    }

    public func markHugsSeen(through: Date) async throws {
        if let injectedError {
            throw injectedError
        }
        lastMarkedSeenThrough = through
        hugs = hugs.map { hug in
            guard hug.seenAtUtc == nil, hug.sentAtUtc <= through else {
                return hug
            }
            return ZajednoHug(
                id: hug.id,
                fromParticipantId: hug.fromParticipantId,
                sentAtUtc: hug.sentAtUtc,
                seenAtUtc: through
            )
        }
    }

    public func stopSharing() async throws {
        if let injectedError {
            throw injectedError
        }
        stopSharingCallCount += 1
        hugs = []
        state = .off
        broadcastState(state)
    }

    // MARK: - Test & Preview Drivers

    public func setState(_ newState: ZajednoState) {
        state = newState
        broadcastState(newState)
    }

    public func setInjectedError(_ error: ZajednoFakeError?) {
        injectedError = error
    }

    public func simulatePartnerJoined(
        id: String = "partner-device",
        displayName: String,
        at timestamp: Date? = nil,
        isOwner: Bool = true
    ) {
        let joinedAt = timestamp ?? clockNow()
        let participants = [
            ZajednoParticipant(id: currentDeviceId, displayName: currentDisplayName, isCurrentDevice: true),
            ZajednoParticipant(
                id: id,
                displayName: ZajednoDisplayName.sanitized(displayName),
                isCurrentDevice: false
            ),
        ]
        state = .sharing(
            ZajednoShareSummary(
                participants: participants,
                isOwner: isOwner,
                lastSyncedAtUtc: joinedAt
            )
        )
        broadcastState(state)
    }

    public func simulateIncomingHug(
        id: UUID = UUID(),
        fromParticipantId: String,
        at sentAtUtc: Date? = nil
    ) {
        let hug = ZajednoHug(
            id: id,
            fromParticipantId: fromParticipantId,
            sentAtUtc: sentAtUtc ?? clockNow(),
            seenAtUtc: nil
        )
        hugs.append(hug)
        broadcastChange(.hugReceived(hug))
    }

    public func emitRemoteChange(_ change: ZajednoRemoteChange) {
        broadcastChange(change)
    }

    private func registerStateContinuation(
        id: UUID,
        continuation: AsyncStream<ZajednoState>.Continuation
    ) {
        stateContinuations[id] = continuation
        continuation.yield(state)
    }

    private func removeStateContinuation(id: UUID) {
        stateContinuations.removeValue(forKey: id)
    }

    private func registerChangeContinuation(
        id: UUID,
        continuation: AsyncStream<ZajednoRemoteChange>.Continuation
    ) {
        changeContinuations[id] = continuation
    }

    private func removeChangeContinuation(id: UUID) {
        changeContinuations.removeValue(forKey: id)
    }

    private func broadcastState(_ newState: ZajednoState) {
        for continuation in stateContinuations.values {
            continuation.yield(newState)
        }
    }

    private func broadcastChange(_ change: ZajednoRemoteChange) {
        for continuation in changeContinuations.values {
            continuation.yield(change)
        }
    }
}
