import Foundation

#if canImport(CloudKit)
import CloudKit
#endif

#if canImport(UIKit) && os(iOS)
import UIKit
#endif

/// Main-actor coordinator routing incoming CloudKit share acceptances and remote pushes
/// to the active `ZajednoSyncEngineAdapter`, buffering cold-launch invites until storage connects.
@MainActor
public final class ZajednoSyncCoordinator {
    public static let shared = ZajednoSyncCoordinator()

    #if canImport(CloudKit)
    private var adapter: ZajednoSyncEngineAdapter?
    private var pendingShareMetadata: CKShare.Metadata?
    #endif

    private init() {}

    #if canImport(CloudKit)
    public func attach(adapter: ZajednoSyncEngineAdapter) {
        self.adapter = adapter
        guard let pending = pendingShareMetadata else { return }
        pendingShareMetadata = nil
        acceptShareMetadata(pending)
    }

    public func acceptShareMetadata(_ metadata: CKShare.Metadata) {
        guard let adapter else {
            pendingShareMetadata = metadata
            return
        }
        let box = ZajednoUncheckedBox(value: metadata)
        Task {
            do {
                try await adapter.acceptCloudKitShare(box)
                ZajednoSyncLog.info("share_accepted")
            } catch {
                ZajednoSyncLog.error("acceptShare", error: error)
            }
        }
    }

    #if canImport(UIKit) && os(iOS)
    public func handleRemoteNotification(userInfo: [AnyHashable: Any]) async -> UIBackgroundFetchResult {
        guard let adapter,
            CKNotification(fromRemoteNotificationDictionary: userInfo) != nil
        else {
            return .noData
        }
        let didChange = await adapter.handleRemotePushFetch()
        return didChange ? .newData : .noData
    }
    #endif
    #endif
}
