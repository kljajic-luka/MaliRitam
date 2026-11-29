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
                : UIColor(red: 45.0 / 255.0, green: 36.0 / 255.0, blue: 51.0 / 255.0, alpha: 1.0)  // #2D2433
        }
        let selectedColor = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 16.0 / 255.0, green: 20.0 / 255.0, blue: 19.0 / 255.0, alpha: 1.0)  // #101413
                : UIColor.white
        }
        let selectedTint = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 189.0 / 255.0, green: 179.0 / 255.0, blue: 218.0 / 255.0, alpha: 1.0)  // #BDB3DA
                : UIColor(red: 90.0 / 255.0, green: 61.0 / 255.0, blue: 107.0 / 255.0, alpha: 1.0)  // #5A3D6B
        }
        let appearance = UISegmentedControl.appearance()
        appearance.selectedSegmentTintColor = selectedTint
        appearance.setTitleTextAttributes([.foregroundColor: normalColor], for: .normal)
        appearance.setTitleTextAttributes([.foregroundColor: selectedColor], for: .selected)
        #endif
    }
}
