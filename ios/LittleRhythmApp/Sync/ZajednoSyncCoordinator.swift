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
    private var onAcceptShareError: (@MainActor (Error) -> Void)?
    #endif

    private init() {}

    #if canImport(CloudKit)
    public func attach(
        adapter: ZajednoSyncEngineAdapter,
        onAcceptShareError: (@MainActor (Error) -> Void)? = nil
    ) {
        self.adapter = adapter
        self.onAcceptShareError = onAcceptShareError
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
                onAcceptShareError?(error)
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
    #endif
}

public enum ZajednoSyncErrorClassifier {
    public static func classify(_ error: Error) -> ZajednoErrorKind {
        #if canImport(CloudKit)
        if let ckError = error as? CKError {
            switch ckError.code {
            case .networkFailure, .networkUnavailable:
                return .offline
            case .quotaExceeded:
                return .quotaExceeded
            case .unknownItem, .permissionFailure, .alreadyShared, .invalidArguments:
                return .expiredInvite
            default:
                break
            }
        }
        #endif
        return .other
    }
}
