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
                ? UIColor(red: 0.902, green: 0.933, blue: 0.914, alpha: 1.0) // #E6EEE9
                : UIColor(red: 0.129, green: 0.169, blue: 0.165, alpha: 1.0) // #212B2A
        }
        let selectedColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.071, green: 0.094, blue: 0.090, alpha: 1.0) // #121817
                : UIColor.white
        }
        let selectedTint = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.624, green: 0.851, blue: 0.761, alpha: 1.0) // #9FD9C2
                : UIColor(red: 0.129, green: 0.376, blue: 0.322, alpha: 1.0) // #216052
        }
        let appearance = UISegmentedControl.appearance()
        appearance.selectedSegmentTintColor = selectedTint
        appearance.setTitleTextAttributes([.foregroundColor: normalColor], for: .normal)
        appearance.setTitleTextAttributes([.foregroundColor: selectedColor], for: .selected)
        #endif
    }
}
