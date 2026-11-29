import Foundation
import LittleRhythmCore
import SwiftUI

#if canImport(Darwin)
import Darwin
#endif

#if canImport(UIKit)
import UIKit
#endif

/// Collects opt-in, strictly zero-PII device metadata for `FeedbackSheet` (`16.11`).
/// Never accesses `UIDevice.current.name`, baby data, or personal identifiers.
@MainActor
enum FeedbackDeviceEnvironment {
    nonisolated static func currentAppVersionBuild() -> String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    static func buildFooter(
        dynamicTypeSize: DynamicTypeSize,
        reduceMotion: Bool,
        resolvedTheme: ResolvedTheme
    ) -> FeedbackDeviceFooter {
        FeedbackDeviceFooter(
            appVersionBuild: currentAppVersionBuild(),
            iosVersion: currentOSVersionLabel(),
            deviceModel: genericHardwareModel(),
            dynamicTypeSize: dynamicTypeLabel(dynamicTypeSize),
            reduceMotionEnabled: reduceMotion,
            resolvedTheme: resolvedTheme
        )
    }

    private static func currentOSVersionLabel() -> String {
        let ver = ProcessInfo.processInfo.operatingSystemVersion
        let versionText =
            ver.patchVersion > 0
            ? "\(ver.majorVersion).\(ver.minorVersion).\(ver.patchVersion)"
            : "\(ver.majorVersion).\(ver.minorVersion)"
        #if os(iOS)
        return "iOS \(versionText)"
        #else
        return versionText
        #endif
    }

    private static func genericHardwareModel() -> String {
        #if canImport(Darwin)
        var sysInfo = utsname()
        if uname(&sysInfo) == 0 {
            let machine = withUnsafePointer(to: &sysInfo.machine) { ptr in
                ptr.withMemoryRebound(to: CChar.self, capacity: Int(_SYS_NAMELEN)) { cString in
                    String(cString: cString)
                }
            }
            if !machine.isEmpty && machine != "x86_64" && machine != "arm64" {
                return machine
            }
        }
        #endif
        #if canImport(UIKit)
        return UIDevice.current.model
        #else
        return "iPhone"
        #endif
    }

    private static let dynamicTypeLabels: [DynamicTypeSize: String] = [
        .xSmall: "xSmall",
        .small: "small",
        .medium: "medium",
        .large: "large (default)",
        .xLarge: "xLarge",
        .xxLarge: "xxLarge",
        .xxxLarge: "xxxLarge",
        .accessibility1: "AX1",
        .accessibility2: "AX2",
        .accessibility3: "AX3",
        .accessibility4: "AX4",
        .accessibility5: "AX5",
    ]

    private static func dynamicTypeLabel(_ size: DynamicTypeSize) -> String {
        dynamicTypeLabels[size] ?? "custom"
    }
}
