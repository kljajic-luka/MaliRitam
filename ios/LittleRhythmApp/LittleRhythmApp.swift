import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

@main
public struct LittleRhythmApp: App {
    #if canImport(UIKit) && os(iOS)
    @UIApplicationDelegateAdaptor(ZajednoAppDelegate.self) private var appDelegate
    #endif

    @State private var store = AppStore.makePersistentStore()

    public init() {
        #if DEBUG
        if !AppStore.isRunningInXCTestHost {
            DiagnosticsManager.shared.start()
        }
        #else
        DiagnosticsManager.shared.start()
        #endif
        Self.configureNavigationBarAppearance()
        Self.configureSegmentedControlAppearance()
    }

    public var body: some Scene {
        WindowGroup {
            RootView(store: store)
        }
    }

    #if canImport(UIKit)
    private static func dynamicColor(darkHex: UInt32, lightHex: UInt32) -> UIColor {
        UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? darkHex : lightHex
            let red = CGFloat((hex >> 16) & 0xFF) / 255.0
            let green = CGFloat((hex >> 8) & 0xFF) / 255.0
            return UIColor(red: red, green: green, blue: CGFloat(hex & 0xFF) / 255.0, alpha: 1.0)
        }
    }
    #endif

    private static func configureNavigationBarAppearance() {
        #if canImport(UIKit)
        let inkColor = dynamicColor(darkHex: 0xD2CEC4, lightHex: 0x2D2433)
        let backgroundColor = dynamicColor(darkHex: 0x101413, lightHex: 0xFFF7EE)
        let standard = UINavigationBarAppearance()
        standard.configureWithDefaultBackground()
        (standard.backgroundColor, standard.shadowColor) = (backgroundColor, .clear)
        (standard.titleTextAttributes, standard.largeTitleTextAttributes) = (
            [.foregroundColor: inkColor], [.foregroundColor: inkColor]
        )
        let scrollEdge = UINavigationBarAppearance()
        scrollEdge.configureWithTransparentBackground()
        (scrollEdge.titleTextAttributes, scrollEdge.largeTitleTextAttributes) = (
            [.foregroundColor: inkColor], [.foregroundColor: inkColor]
        )
        let navBar = UINavigationBar.appearance()
        (navBar.standardAppearance, navBar.compactAppearance, navBar.scrollEdgeAppearance) = (
            standard, standard, scrollEdge
        )
        (navBar.titleTextAttributes, navBar.largeTitleTextAttributes) = (
            [.foregroundColor: inkColor], [.foregroundColor: inkColor]
        )
        #endif
    }

    private static func configureSegmentedControlAppearance() {
        #if canImport(UIKit)
        let normalColor = dynamicColor(darkHex: 0xD2CEC4, lightHex: 0x2D2433)
        let selectedColor = dynamicColor(darkHex: 0x101413, lightHex: 0xFFFFFF)
        let selectedTint = dynamicColor(darkHex: 0xBDB3DA, lightHex: 0x5A3D6B)
        let appearance = UISegmentedControl.appearance()
        appearance.selectedSegmentTintColor = selectedTint
        appearance.setTitleTextAttributes([.foregroundColor: normalColor], for: .normal)
        appearance.setTitleTextAttributes([.foregroundColor: selectedColor], for: .selected)
        #endif
    }
}
