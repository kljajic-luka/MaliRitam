import Foundation

#if canImport(CloudKit)
import CloudKit
#endif

#if canImport(UIKit) && os(iOS)
import UIKit

public final class ZajednoAppDelegate: NSObject, UIApplicationDelegate {
    public func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = ZajednoSceneDelegate.self
        return configuration
    }

    public func application(
        _ application: UIApplication,
        didReceiveRemoteNotification userInfo: [AnyHashable: Any]
    ) async -> UIBackgroundFetchResult {
        guard application.isProtectedDataAvailable else {
            ZajednoSyncLog.notice("push_deferred_locked", reason: "protected_data_unavailable")
            return .noData
        }
        #if canImport(CloudKit)
        return await ZajednoSyncCoordinator.shared.handleRemoteNotification(userInfo: userInfo)
        #else
        return .noData
        #endif
    }
}

public final class ZajednoSceneDelegate: NSObject, UIWindowSceneDelegate {
    public func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        #if canImport(CloudKit)
        if let shareMetadata = connectionOptions.cloudKitShareMetadata {
            ZajednoSyncCoordinator.shared.acceptShareMetadata(shareMetadata)
        }
        #endif
    }

    #if canImport(CloudKit)
    public func windowScene(
        _ windowScene: UIWindowScene,
        userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata
    ) {
        ZajednoSyncCoordinator.shared.acceptShareMetadata(cloudKitShareMetadata)
    }
    #endif
}
#endif
