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

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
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
        let atAccessibilitySize = dynamicTypeSize.isAccessibilitySize
        Group {
            if atAccessibilitySize {
                VStack(spacing: NotebookSpacing.xxs) {
                    tabRow(items.prefix(2), animation: tabMotion.tabPillAnimation)
                    tabRow(items.suffix(2), animation: tabMotion.tabPillAnimation)
                }
                .padding(NotebookSpacing.xxs)
                .ritamFloatingSurface(
                    palette: palette, in: RoundedRectangle(cornerRadius: NotebookSpacing.tileCornerRadius)
                )
            } else {
                tabRow(items[...], animation: tabMotion.tabPillAnimation)
                    .padding(NotebookSpacing.xxs)
                    .ritamFloatingSurface(palette: palette)
            }
        }
        .animation(tabMotion.tabPillAnimation, value: selectedTab)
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

    private func tabRow(_ row: ArraySlice<TabItem>, animation: Animation?) -> some View {
        HStack(spacing: NotebookSpacing.xxs) {
            ForEach(row) { item in tabButton(item: item, pillAnimation: animation) }
        }
    }

    private func tabButton(item: TabItem, pillAnimation: Animation?) -> some View {
        let isSelected = selectedTab == item.id
        return Button {
            guard selectedTab != item.id else { return }
            withAnimation(pillAnimation) { selectedTab = item.id }
        } label: {
            VStack(spacing: 2) {
                if !dynamicTypeSize.isAccessibilitySize {
                    Image(systemName: isSelected ? "\(item.symbol).fill" : item.symbol)
                        .font(.subheadline.weight(isSelected ? .semibold : .regular))
                        .symbolRenderingMode(.hierarchical)
                        .accessibilityHidden(true)
                }
                Text(item.title)
                    .font(.footnote.weight(isSelected ? .semibold : .medium))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .foregroundStyle(isSelected ? palette.tintDelightInk : palette.secondaryText)
            .padding(.horizontal, NotebookSpacing.xxs)
            .frame(maxWidth: .infinity, minHeight: 48)
            .contentShape(Rectangle())
            .background { if isSelected { activePillBackground } }
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(item.title)
        .accessibilityInputLabels([item.title])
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
