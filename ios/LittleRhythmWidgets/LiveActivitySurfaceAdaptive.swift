import RhythmSharedBridge
import SwiftUI
import WidgetKit

#if canImport(ActivityKit) && os(iOS)
/// iOS 27 Dynamic Island width adaptation (`FD #25` part 2, `ADR-038`).
///
/// In landscape, on iPhone Duo, and with two running Live Activities, iOS 27 sets
/// `isDynamicIslandLimitedInWidth` and the compact/minimal views must fit a 28 pt circle.
/// Older systems never limit the width, so they always get `regular`.
struct DynamicIslandWidthAdaptive<Regular: View, Limited: View>: View {
    @ViewBuilder let regular: () -> Regular
    @ViewBuilder let limited: () -> Limited

    var body: some View {
        if #available(iOS 27.0, *) {
            DynamicIslandWidthReader(regular: regular, limited: limited)
        } else {
            regular()
        }
    }
}

@available(iOS 27.0, *)
private struct DynamicIslandWidthReader<Regular: View, Limited: View>: View {
    @Environment(\.isDynamicIslandLimitedInWidth) private var isLimitedInWidth
    let regular: () -> Regular
    let limited: () -> Limited

    var body: some View {
        if isLimitedInWidth {
            let side = CGFloat(LiveActivitySurfaceLayout.limitedWidthCircleDiameter)
            // Never an EmptyView here: an empty compact region can force a large minimum size on iOS 27.
            limited().frame(maxWidth: side, maxHeight: side)
        } else {
            regular()
        }
    }
}

/// Lock Screen vs StandBy host for a Live Activity (Spec §6.6 "StandBy night": large bold numbers, no hedgehog).
///
/// StandBy shows the Lock Screen view scaled up without the widget container background; the
/// edge-to-edge colour then comes only from `activityBackgroundTint` (Night ink), so nothing
/// may depend on an inner card colour. `isStandBy` is true exactly when the container background is hidden.
struct LiveActivityHostReader<Content: View>: View {
    @Environment(\.showsWidgetContainerBackground) private var showsWidgetContainerBackground
    @ViewBuilder let content: (_ isStandBy: Bool) -> Content

    var body: some View {
        content(!showsWidgetContainerBackground)
    }
}

/// One glyph sized for the limited-width circle; carries the spoken text so VoiceOver keeps the meaning.
struct LimitedWidthGlyph: View {
    let systemName: String
    let color: Color
    let spokenLabel: String

    var body: some View {
        Image(systemName: systemName)
            .resizable().scaledToFit()
            .frame(
                width: CGFloat(LiveActivitySurfaceLayout.limitedWidthGlyphSize),
                height: CGFloat(LiveActivitySurfaceLayout.limitedWidthGlyphSize)
            )
            .foregroundStyle(color)
            .accessibilityLabel(spokenLabel)
    }
}
#endif
