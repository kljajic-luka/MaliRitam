import Foundation

#if canImport(UIKit)
import UIKit
#endif

/// Resolves bundled image assets across Xcode targets (`Bundle.main`) and
/// Swift Playgrounds `.swiftpm` app modules (`Bundle.module` or `Bundle.main`).
enum AppAssetLookup {
    static func bundleContaining(named name: String) -> Bundle? {
        #if canImport(UIKit)
        if UIImage(named: name, in: .main, compatibleWith: nil) != nil {
            return .main
        }
        #if SWIFT_PLAYGROUNDS
        if UIImage(named: name, in: .module, compatibleWith: nil) != nil {
            return .module
        }
        #endif
        return nil
        #else
        _ = name
        return nil
        #endif
    }
}
