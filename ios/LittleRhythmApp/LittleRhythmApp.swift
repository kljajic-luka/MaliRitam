import LittleRhythmCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

@main
public struct LittleRhythmApp: App {
    @State private var store = AppStore.makePersistentStore()

    public init() {
        DiagnosticsManager.shared.start()
        Self.configureSegmentedControlAppearance()
    }

    public var body: some Scene {
        WindowGroup {
            RootView(store: store)
        }
    }

    private static func configureSegmentedControlAppearance() {
        #if canImport(UIKit)
        let normalColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 228.0 / 255.0, green: 230.0 / 255.0, blue: 225.0 / 255.0, alpha: 1.0)  // #E4E6E1
                : UIColor(red: 0.129, green: 0.169, blue: 0.165, alpha: 1.0)  // #212B2A
        }
        let selectedColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 16.0 / 255.0, green: 20.0 / 255.0, blue: 19.0 / 255.0, alpha: 1.0)  // #101413
                : UIColor.white
        }
        let selectedTint = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 152.0 / 255.0, green: 209.0 / 255.0, blue: 186.0 / 255.0, alpha: 1.0)  // #98D1BA
                : UIColor(red: 0.129, green: 0.376, blue: 0.322, alpha: 1.0)  // #216052
        }
        let appearance = UISegmentedControl.appearance()
        appearance.selectedSegmentTintColor = selectedTint
        appearance.setTitleTextAttributes([.foregroundColor: normalColor], for: .normal)
        appearance.setTitleTextAttributes([.foregroundColor: selectedColor], for: .selected)
        #endif
    }
}
