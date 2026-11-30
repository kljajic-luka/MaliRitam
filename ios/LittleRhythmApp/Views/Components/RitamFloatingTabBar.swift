import LittleRhythmCore
import SwiftUI

/// Reports Home's pinned 3-pad dock height so `RootView` floats `UndoToastHost` above the pads.
struct HomePinnedDockHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Reports the rendered height of `RitamFloatingTabBar` so `RootView` clears pinned Home pads accurately.
struct RitamFloatingTabBarHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
}

/// Groups floating Undo pill and tab bar in `GlassEffectContainer` on iOS 26 (`ADR-034`, Spec §3).
struct RitamFloatingChromeContainer<Content: View>: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @ViewBuilder let content: () -> Content

    var body: some View {
        if #available(iOS 26, *), !reduceTransparency {
            GlassEffectContainer(spacing: 12) { content() }
        } else {
            content()
        }
    }
}

/// Build #1 floating capsule tab bar (`ADR-034`, Spec §1, §3, §4, §6.1) consuming `tabPillAnimation`.
struct RitamFloatingTabBar: View {
    static let reservedBottomHeight: CGFloat = 76
    static let defaultHeight: CGFloat = 64

    @Binding var selectedTab: MainTab
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    @Namespace private var tabPillNamespace

    private struct TabItem: Identifiable {
        let id: MainTab
        let title: String
        let symbol: String
    }

    private var items: [TabItem] {
        [
            TabItem(id: .home, title: l10n.tabHome, symbol: "house"),
            TabItem(id: .rhythm, title: l10n.tabRhythm, symbol: "clock"),
            TabItem(id: .science, title: l10n.tabScience, symbol: "book"),
            TabItem(id: .history, title: l10n.tabHistory, symbol: "list.bullet.rectangle.portrait"),
        ]
    }

    var body: some View {
        let tabMotion = MotionResolver.resolve(.tab, reduceMotion: reduceMotion, clock: clock)
        HStack(spacing: NotebookSpacing.xxs) {
            ForEach(items) { item in tabButton(item: item, pillAnimation: tabMotion.tabPillAnimation) }
        }
        .animation(tabMotion.tabPillAnimation, value: selectedTab)
        .padding(NotebookSpacing.xxs)
        .ritamFloatingSurface(palette: palette, in: Capsule())
        .padding(.horizontal, NotebookSpacing.screenInset)
        .padding(.bottom, NotebookSpacing.xs)
        .background {
            GeometryReader { proxy in
                Color.clear.preference(key: RitamFloatingTabBarHeightKey.self, value: proxy.size.height)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isTabBar)
    }

    private func tabButton(item: TabItem, pillAnimation: Animation?) -> some View {
        let isSelected = selectedTab == item.id
        return Button {
            guard selectedTab != item.id else { return }
            withAnimation(pillAnimation) { selectedTab = item.id }
        } label: {
            VStack(spacing: 2) {
                Image(systemName: isSelected ? "\(item.symbol).fill" : item.symbol)
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxLarge)
                    .accessibilityHidden(true)
                Text(item.title)
                    .font(.footnote.weight(isSelected ? .semibold : .medium))
                    .dynamicTypeSize(...DynamicTypeSize.xLarge)
                    .lineLimit(1).minimumScaleFactor(0.75)
            }
            .foregroundStyle(isSelected ? palette.tintDelightInk : palette.secondaryText)
            .frame(maxWidth: .infinity, minHeight: 48).padding(.horizontal, NotebookSpacing.xxs)
            .background { if isSelected { activePillBackground } }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(item.title)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private var activePillBackground: some View {
        if reduceMotion {
            Capsule().fill(palette.tintDelight)
        } else {
            Capsule().fill(palette.tintDelight).matchedGeometryEffect(id: "activeTabPill", in: tabPillNamespace)
        }
    }
}
