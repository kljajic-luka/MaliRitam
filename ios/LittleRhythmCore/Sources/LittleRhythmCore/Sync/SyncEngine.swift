import Foundation

public enum OutboxOpKind: String, Codable, Sendable {
    case upsert
    case softDelete = "soft_delete"
    case restore
}

public enum OutboxOpState: String, Codable, Sendable {
    case pending
    case inFlight = "in_flight"
    case acked
    case failed
}

public struct OutboxOp: Identifiable, Equatable, Codable, Sendable {
    public var id: UUID { opId }
    public let opId: UUID
    public let entityType: String
    public let entityId: UUID
    public let baseRev: Int
    public let opKind: OutboxOpKind
    public let payloadJson: String
    public var state: OutboxOpState
    public var attemptCount: Int
    public let createdAtUtc: Date
    public var updatedAtUtc: Date

    public init(
        opId: UUID = UUID(),
        entityType: String,
        entityId: UUID,
        baseRev: Int,
        opKind: OutboxOpKind,
        payloadJson: String,
        state: OutboxOpState = .pending,
        attemptCount: Int = 0,
        createdAtUtc: Date,
        updatedAtUtc: Date
    ) {
        self.opId = opId
        self.entityType = entityType
        self.entityId = entityId
        self.baseRev = baseRev
        self.opKind = opKind
        self.payloadJson = payloadJson
        self.state = state
        self.attemptCount = attemptCount
        self.createdAtUtc = createdAtUtc
        self.updatedAtUtc = updatedAtUtc
    }
}

public enum SyncStatus: Equatable, Sendable {
    case disabled
    case idle(lastSyncedAtUtc: Date?)
    case syncing
    case error(String)
}

public struct SyncPullResult: Equatable, Sendable {
    public let appliedCount: Int
    public let cursor: String?

    public init(appliedCount: Int = 0, cursor: String? = nil) {
        self.appliedCount = appliedCount
        self.cursor = cursor
    }
}

public struct SyncPushResult: Equatable, Sendable {
    public let pushedCount: Int
    public let failedCount: Int

    public init(pushedCount: Int = 0, failedCount: Int = 0) {
        self.pushedCount = pushedCount
        self.failedCount = failedCount
    }
}

public protocol SyncEngine: Sendable {
    var status: SyncStatus { get async }
    func pullDelta() async throws -> SyncPullResult
    func pushPendingOutbox() async throws -> SyncPushResult
    func resetLocalSyncState() async throws
}

/// Release 1.0 no-op sync engine: strictly local-only storage, zero network calls.
public struct LocalOnlySyncEngine: SyncEngine, Sendable {
    public init() {}

    public var status: SyncStatus {
        get async { .disabled }
    }

    public func pullDelta() async throws -> SyncPullResult {
        SyncPullResult()
    }

    public func pushPendingOutbox() async throws -> SyncPushResult {
        SyncPushResult()
    }

    public func resetLocalSyncState() async throws {}
}
