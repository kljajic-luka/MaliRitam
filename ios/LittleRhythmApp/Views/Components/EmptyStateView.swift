import LittleRhythmCore
import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// Named mascot slot states for calm empty views (`design/mascot/README.md`).
/// Renders an SF Symbol placeholder until Session 11 integrates curated gouache hedgehog 02 art.
public enum EmptyStateMascot: Hashable, Sendable {
    case none, resting, searching, sleeping, reading, privacy

    var assetSlug: String? {
        switch self {
        case .none: return nil
        case .resting: return "resting"
        case .searching: return "searching"
        case .sleeping: return "sleeping"
        case .reading: return "reading"
        case .privacy: return "privacy"
        }
    }

    var placeholderSymbol: String? {
        switch self {
        case .none: return nil
        case .resting: return "moon.stars.fill"
        case .searching: return "magnifyingglass"
        case .sleeping: return "moon.zzz.fill"
        case .reading: return "book.closed.fill"
        case .privacy: return "lock.shield.fill"
        }
    }

    func placeholderColors(in palette: NurseryPalette) -> (background: Color, ink: Color) {
        switch self {
        case .none, .searching: return (palette.elevatedSurface, palette.secondaryText)
        case .resting, .sleeping: return (palette.tintSleep, palette.tintSleepInk)
        case .reading: return (palette.tintDiaper, palette.tintDiaperInk)
        case .privacy: return (palette.elevatedSurface, palette.accent)
        }
    }
}

/// Reusable Calm Premium (ADR-024) empty state with an optional mascot slot and action CTA.
/// Use `state: .none` on Home's main logging surface so 2-tap capture stays mascot-free.
public struct EmptyStateView: View {
    public let state: EmptyStateMascot
    public let title: String
    public let message: String
    public let palette: NurseryPalette
    public let actionTitle: String?
    public let compact: Bool
    public let embedInCard: Bool
    public let action: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(
        state: EmptyStateMascot,
        title: String,
        message: String,
        palette: NurseryPalette,
        actionTitle: String? = nil,
        compact: Bool = false,
        embedInCard: Bool = true,
        action: (() -> Void)? = nil
    ) {
        self.state = state
        self.title = title
        self.message = message
        self.palette = palette
        self.actionTitle = actionTitle
        self.compact = compact
        self.embedInCard = embedInCard
        self.action = action
    }

    public var body: some View {
        Group {
            if embedInCard {
                content.nurseryCard(palette: palette)
            } else {
                content.padding(NotebookSpacing.md)
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if compact {
            HStack(alignment: .center, spacing: NotebookSpacing.md) {
                if state != .none, !dynamicTypeSize.isAccessibilitySize {
                    MascotSlotView(state: state, palette: palette, size: 52)
                }
                textStack(titleStyle: .subheadline, bodyFont: .footnote)
            }
            .accessibilityElement(children: action == nil ? .combine : .contain)
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                if state != .none {
                    MascotSlotView(state: state, palette: palette, size: dynamicTypeSize.isAccessibilitySize ? 52 : 60)
                }
                textStack(titleStyle: .headline, bodyFont: .subheadline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: action == nil ? .combine : .contain)
        }
    }

    private func textStack(titleStyle: Font.TextStyle, bodyFont: Font) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(title)
                .titleRounded(titleStyle, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Text(message)
                .font(bodyFont)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
            if let actionTitle, let action {
                Button(action: action) {
                    Text(actionTitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.accent)
                        .padding(.horizontal, NotebookSpacing.md)
                        .frame(minHeight: NotebookSpacing.minHitTarget)
                        .background(
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .fill(palette.elevatedSurface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                                .stroke(palette.border, lineWidth: 1)
                        )
                }
                .buttonStyle(PressableButtonStyle())
                .padding(.top, NotebookSpacing.xs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct MascotSlotView: View {
    let state: EmptyStateMascot
    let palette: NurseryPalette
    let size: CGFloat

    private var assetName: String? {
        state.assetSlug.map { "mascot_\($0)_\(palette.resolvedTheme == .night ? "night" : "day")" }
    }

    private var hasMascotAsset: Bool {
        #if canImport(UIKit)
        return assetName.flatMap { UIImage(named: $0) } != nil
        #else
        return false
        #endif
    }

    var body: some View {
        let colors = state.placeholderColors(in: palette)
        Group {
            if let assetName, hasMascotAsset {
                Image(assetName).resizable().scaledToFit()
            } else if let symbolName = state.placeholderSymbol {
                ZStack {
                    Circle().fill(colors.background)
                    Image(systemName: symbolName)
                        .font(.title3.weight(.regular))
                        .symbolRenderingMode(.hierarchical)
                        .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                        .foregroundStyle(colors.ink)
                }
            }
        }
        .frame(width: size, height: size)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}
