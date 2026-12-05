import Foundation
import SwiftUI

#if canImport(CloudKit) && canImport(UIKit) && os(iOS)
import CloudKit
import UIKit
#endif

/// Opaque main-actor handle for a prepared CloudKit share session, keeping `import CloudKit` isolated to `Sync/`.
@MainActor
public final class ZajednoCloudShareSession: Identifiable {
    public let id = UUID()
    #if canImport(CloudKit)
    let prepared: ZajednoPreparedShare
    weak var adapter: ZajednoSyncEngineAdapter?

    init(prepared: ZajednoPreparedShare, adapter: ZajednoSyncEngineAdapter? = nil) {
        self.prepared = prepared
        self.adapter = adapter
    }
    #endif
}

/// Native `UICloudSharingController` invite and participant management sheet (`FD #27` D9, D11, D14).
struct ZajednoCloudSharingView: View {
    let session: ZajednoCloudShareSession
    let colorScheme: ColorScheme?
    let shareTitle: String
    let onDidSaveShare: @MainActor () -> Void
    let onDidStopSharing: @MainActor () -> Void
    let onFailedToSave: @MainActor () -> Void

    var body: some View {
        #if canImport(CloudKit) && canImport(UIKit) && os(iOS)
        ZajednoCloudSharingRepresentable(
            session: session,
            colorScheme: colorScheme,
            shareTitle: shareTitle,
            onDidSaveShare: onDidSaveShare,
            onDidStopSharing: onDidStopSharing,
            onFailedToSave: onFailedToSave
        )
        .ignoresSafeArea()
        #else
        EmptyView()
        #endif
    }
}

#if canImport(CloudKit) && canImport(UIKit) && os(iOS)
private struct ZajednoCloudSharingRepresentable: UIViewControllerRepresentable {
    let session: ZajednoCloudShareSession
    let colorScheme: ColorScheme?
    let shareTitle: String
    let onDidSaveShare: @MainActor () -> Void
    let onDidStopSharing: @MainActor () -> Void
    let onFailedToSave: @MainActor () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(
            adapter: session.adapter,
            shareTitle: shareTitle,
            onDidSaveShare: onDidSaveShare,
            onDidStopSharing: onDidStopSharing,
            onFailedToSave: onFailedToSave
        )
    }

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(
            share: session.prepared.share,
            container: session.prepared.container
        )
        controller.availablePermissions = [.allowReadWrite, .allowPrivate]
        controller.delegate = context.coordinator
        controller.modalPresentationStyle = .formSheet
        controller.overrideUserInterfaceStyle = Self.interfaceStyle(for: colorScheme)
        return controller
    }

    func updateUIViewController(_ uiViewController: UICloudSharingController, context: Context) {
        context.coordinator.shareTitle = shareTitle
        uiViewController.overrideUserInterfaceStyle = Self.interfaceStyle(for: colorScheme)
    }

    private static func interfaceStyle(for colorScheme: ColorScheme?) -> UIUserInterfaceStyle {
        switch colorScheme {
        case .dark: return .dark
        case .light: return .light
        default: return .unspecified
        }
    }

    @MainActor
    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        weak var adapter: ZajednoSyncEngineAdapter?
        var shareTitle: String
        let onDidSaveShare: @MainActor () -> Void
        let onDidStopSharing: @MainActor () -> Void
        let onFailedToSave: @MainActor () -> Void

        init(
            adapter: ZajednoSyncEngineAdapter?,
            shareTitle: String,
            onDidSaveShare: @escaping @MainActor () -> Void,
            onDidStopSharing: @escaping @MainActor () -> Void,
            onFailedToSave: @escaping @MainActor () -> Void
        ) {
            self.adapter = adapter
            self.shareTitle = shareTitle
            self.onDidSaveShare = onDidSaveShare
            self.onDidStopSharing = onDidStopSharing
            self.onFailedToSave = onFailedToSave
        }

        func itemTitle(for csc: UICloudSharingController) -> String? {
            shareTitle
        }

        func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {
            let shareBox = csc.share.map(ZajednoUncheckedBox.init(value:))
            let adapter = self.adapter
            let onDidSave = self.onDidSaveShare
            Task { @MainActor in
                if let shareBox, let adapter {
                    await adapter.handleUIShareSaved(shareBox)
                }
                onDidSave()
            }
        }

        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
            onDidStopSharing()
        }

        func cloudSharingController(
            _ csc: UICloudSharingController,
            failedToSaveShareWithError error: any Error
        ) {
            ZajednoSyncLog.error("cloudSharingController", error: error)
            onFailedToSave()
        }
    }
}
#endif
