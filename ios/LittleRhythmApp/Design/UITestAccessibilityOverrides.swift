#if DEBUG || LR_ALLOW_SYNTHETIC_FIXTURES
import SwiftUI

/// SwiftUI's environment is the source of truth for simulator layout and animation tests.
struct UITestAccessibilityOverrides: ViewModifier {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        let args = ProcessInfo.processInfo.arguments
        let usesAX5 = args.contains("UICTContentSizeCategoryAccessibilityExtraExtraExtraLarge")
        content
            .environment(\.dynamicTypeSize, usesAX5 ? .accessibility5 : dynamicTypeSize)
            .environment(
                \.accessibilityReduceMotion, args.contains("-UIAccessibilityReduceMotionEnabled") || reduceMotion)
    }
}
#endif
