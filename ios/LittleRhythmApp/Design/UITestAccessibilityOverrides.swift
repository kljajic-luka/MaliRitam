#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
import SwiftUI

/// Apply the screenshot runner's AX5 setting directly for SwiftUI layout tests.
struct UITestAccessibilityOverrides: ViewModifier {
    func body(content: Content) -> some View {
        if ProcessInfo.processInfo.arguments.contains("UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge") {
            content.dynamicTypeSize(.accessibility5)
        } else {
            content
        }
    }
}
#endif
