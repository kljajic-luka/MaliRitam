import Foundation

#if canImport(CloudKit)
import CloudKit
#endif

#if canImport(UIKit) && os(iOS)
import UIKit
#endif

protocol ZajednoShareSyncing: Sendable {
    #if canImport(CloudKit)
    func acceptCloudKitShare(_ metadataBox: ZajednoUncheckedBox<CKShare.Metadata>) async throws
    #endif
    func handleRemotePushFetch() async -> Bool
}

/// Main-actor coordinator routing incoming CloudKit share acceptances and remote pushes
/// to the active `ZajednoShareSyncing` adapter, buffering cold-launch invites until storage connects.
@MainActor
public final class ZajednoSyncCoordinator {
    public static let shared = ZajednoSyncCoordinator()

    private var adapter: (any ZajednoShareSyncing)?
    private var pendingShareAcceptance: (@Sendable (any ZajednoShareSyncing) async throws -> Void)?
    private(set) var lastAcceptanceTask: Task<Void, Never>?

    init() {}

    func attach(adapter: any ZajednoShareSyncing) {
        self.adapter = adapter
        guard let pending = pendingShareAcceptance else { return }
        pendingShareAcceptance = nil
        dispatchShareAcceptance(pending, to: adapter)
    }

    #if canImport(CloudKit)
    public func acceptShareMetadata(_ metadata: CKShare.Metadata) {
        let box = ZajednoUncheckedBox(value: metadata)
        acceptShare { syncAdapter in
            try await syncAdapter.acceptCloudKitShare(box)
        }
    }
    #endif

    func acceptShare(_ operation: @escaping @Sendable (any ZajednoShareSyncing) async throws -> Void) {
        guard let adapter else {
            pendingShareAcceptance = operation
            return
        }
        dispatchShareAcceptance(operation, to: adapter)
    }

    private func dispatchShareAcceptance(
        _ operation: @escaping @Sendable (any ZajednoShareSyncing) async throws -> Void,
        to adapter: any ZajednoShareSyncing
    ) {
        lastAcceptanceTask = Task {
            do {
                try await operation(adapter)
                ZajednoSyncLog.info("share_accepted")
            } catch {
                ZajednoSyncLog.error("acceptShare", error: error)
            }
        }
    }

    #if canImport(UIKit) && os(iOS)
    public func handleCloudKitRemotePush() async -> UIBackgroundFetchResult {
        guard let adapter else {
            return .noData
        }
        let didChange = await adapter.handleRemotePushFetch()
        return didChange ? .newData : .noData
    }
    #endif
}
