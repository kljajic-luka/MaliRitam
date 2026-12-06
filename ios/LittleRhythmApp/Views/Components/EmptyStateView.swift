import LittleRhythmCore
import SwiftUI

/// Named mascot slot states for calm empty views (`design/mascot/README.md`).
public enum EmptyStateMascot: Hashable, Sendable {
    case none, resting, searching, sleeping, reading, privacy

    var mascotState: MascotState? {
        switch self {
        case .none: return nil
        case .resting: return .resting
        case .searching: return .searching
        case .sleeping: return .sleeping
        case .reading: return .reading
        case .privacy: return .privacy
        }
    }
}

/// Reusable Calm Premium (ADR-024) empty state with an optional animated mascot and action CTA.
/// Use `state: .none` on Home's main logging surface so 2-tap capture stays mascot-free.
public struct EmptyStateView: View {
    public let state: EmptyStateMascot
    public let title: String
    public let message: String
    public let palette: NurseryPalette
    public let actionTitle: String?
    public let secondaryActionTitle: String?
    public let compact: Bool
    public let embedInCard: Bool
    public let action: (() -> Void)?
    public let secondaryAction: (() -> Void)?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(
        state: EmptyStateMascot,
        title: String,
        message: String,
        palette: NurseryPalette,
        actionTitle: String? = nil,
        secondaryActionTitle: String? = nil,
        compact: Bool = false,
        embedInCard: Bool = true,
        action: (() -> Void)? = nil,
        secondaryAction: (() -> Void)? = nil
    ) {
        self.state = state
        self.title = title
        self.message = message
        self.palette = palette
        self.actionTitle = actionTitle
        self.secondaryActionTitle = secondaryActionTitle
        self.compact = compact
        self.embedInCard = embedInCard
        self.action = action
        self.secondaryAction = secondaryAction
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
                if let mascotState = state.mascotState, !dynamicTypeSize.isAccessibilitySize {
                    MascotView(state: mascotState, palette: palette, size: 56)
                }
                textStack(titleStyle: .subheadline, bodyFont: .footnote)
            }
            .accessibilityElement(children: (action == nil && secondaryAction == nil) ? .combine : .contain)
        } else {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                if let mascotState = state.mascotState {
                    MascotView(
                        state: mascotState,
                        palette: palette,
                        size: dynamicTypeSize.isAccessibilitySize ? 56 : 76
                    )
                }
                textStack(titleStyle: .headline, bodyFont: .subheadline)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: (action == nil && secondaryAction == nil) ? .combine : .contain)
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
            if actionTitle != nil || secondaryActionTitle != nil {
                let actionsLayout =
                    dynamicTypeSize.isAccessibilitySize
                    ? AnyLayout(VStackLayout(alignment: .leading, spacing: NotebookSpacing.xs))
                    : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
                actionsLayout {
                    if let actionTitle, let action {
                        emptyActionButton(title: actionTitle, isPrimary: true, action: action)
                    }
                    if let secondaryActionTitle, let secondaryAction {
                        emptyActionButton(title: secondaryActionTitle, isPrimary: false, action: secondaryAction)
                    }
                }
                .padding(.top, NotebookSpacing.xs)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func emptyActionButton(title: String, isPrimary: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isPrimary ? palette.accent : palette.secondaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.xs)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(isPrimary ? palette.elevatedSurface : palette.surface)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
        .buttonStyle(PressableButtonStyle())
    }
}
