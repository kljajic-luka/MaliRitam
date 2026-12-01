import Foundation
import RhythmDomain

extension EventService {
    /// Atomically and idempotently replays all queued operations in `PendingIntentOps.jsonl`
    /// once Class A SQLite is accessible again, refreshing `WidgetProjectionStore` when mutations apply.
    @discardableResult
    public func replayPendingIntentSpool() async throws -> Int {
        guard let intentSpool else { return 0 }
        let readResult = try await intentSpool.readPending()
        if readResult.operations.isEmpty && readResult.malformedLineCount == 0 {
            return 0
        }

        var processedIds = Set<UUID>()
        var appliedCount = 0

        for operation in readResult.operations {
            do {
                let didMutate = try await applyPendingIntentOpIfNeeded(operation)
                processedIds.insert(operation.id)
                if didMutate {
                    appliedCount += 1
                }
            } catch {
                if PendingIntentDispatcher.isDatabaseLockOrAccessError(error) {
                    if !processedIds.isEmpty {
                        try? await intentSpool.acknowledge(processedIds: processedIds, dropMalformedLines: false)
                    }
                    CoreDiagnosticsLog.intentSpoolReplayPaused(
                        processedCount: processedIds.count,
                        error: error
                    )
                    throw error
                }
                processedIds.insert(operation.id)
            }
        }

        try await intentSpool.acknowledge(processedIds: processedIds, dropMalformedLines: true)
        if appliedCount > 0 {
            try? await syncWidgetProjection()
        }
        CoreDiagnosticsLog.intentSpoolReplayed(
            queuedCount: readResult.operations.count,
            appliedCount: appliedCount,
            malformedCount: readResult.malformedLineCount
        )
        return appliedCount
    }

    private func applyPendingIntentOpIfNeeded(_ operation: PendingIntentOp) async throws -> Bool {
        if try await repository.hasAppliedIntentOp(id: operation.id) {
            return false
        }
        if try await repository.fetchEvent(id: operation.id, includeDeleted: true) != nil {
            try await repository.markIntentOpApplied(id: operation.id, at: clock.now)
            return false
        }

        let didMutate = try await executeReplayedOp(operation)
        try await repository.markIntentOpApplied(id: operation.id, at: clock.now)
        return didMutate
    }

    private func executeReplayedOp(_ operation: PendingIntentOp) async throws -> Bool {
        switch operation.kind {
        case .stopSleep:
            return try await replayStopSleep(operation)
        case .switchBreastSide:
            return try await replaySwitchBreastSide(operation)
        case .togglePauseFeed:
            return try await replayTogglePauseFeed(operation)
        case .stopFeed:
            return try await replayStopFeed(operation)
        case .startSleep:
            return try await replayStartSleep(operation)
        case .startFeed:
            return try await replayStartFeed(operation)
        case .logFeed:
            return try await replayLogFeed(operation)
        case .logDiaper:
            return try await replayLogDiaper(operation)
        }
    }

    func resolvedTimeZone(for identifier: String) -> TimeZone {
        TimeZone(identifier: identifier) ?? clock.timeZone
    }
}
