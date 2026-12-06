import SwiftUI

/// Crisp physical-pixel (`1 / displayScale`) hairline divider separating notebook canvas rows.
public struct NotebookHairlineDivider: View {
    let palette: NurseryPalette

    @Environment(\.displayScale) private var displayScale

    public init(palette: NurseryPalette) {
        self.palette = palette
    }

    public var body: some View {
        Rectangle()
            .fill(palette.hairline)
            .frame(height: 1.0 / max(displayScale, 1.0))
    }
}

/// Shared surface container without internal padding so hairline dividers span edge-to-edge.
public struct NotebookLedgerSurfaceModifier: ViewModifier {
    let palette: NurseryPalette
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var strokeColor: Color?

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .clipShape(shape)
            .ritamCardSurface(palette: palette, cornerRadius: cornerRadius, strokeColor: strokeColor)
    }
}

/// Calm padded surface container.
public struct NurseryCardModifier: ViewModifier {
    let palette: NurseryPalette
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var strokeColor: Color?

    public func body(content: Content) -> some View {
        content
            .padding(NotebookSpacing.md)
            .ritamCardSurface(palette: palette, cornerRadius: cornerRadius, strokeColor: strokeColor)
    }
}

/// Inline validation error banner rendered inside modal capture/edit/settings sheets
/// so validation feedback is never hidden behind an active sheet.
public struct InlineErrorBanner: View {
    let message: String
    let closeTitle: String
    let palette: NurseryPalette
    let onDismiss: () -> Void

    public init(
        message: String,
        closeTitle: String,
        palette: NurseryPalette,
        onDismiss: @escaping () -> Void
    ) {
        self.message = message
        self.closeTitle = closeTitle
        self.palette = palette
        self.onDismiss = onDismiss
    }

    public var body: some View {
        let shape = RoundedRectangle(
            cornerRadius: NotebookSpacing.surfaceCornerRadius,
            style: .continuous
        )
        HStack(spacing: NotebookSpacing.sm) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(palette.warningAccent)
                .accessibilityHidden(true)
            Text(message)
                .font(.footnote)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
            Button(action: onDismiss) {
                Text(closeTitle)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.warningAccent)
                    .lineLimit(nil)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, NotebookSpacing.xs)
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(NotebookSpacing.md)
        .background(shape.fill(palette.elevatedSurface))
        .overlay(shape.stroke(palette.warningAccent, lineWidth: 1))
    }
}

@MainActor
public func dismissActiveKeyboard() {
    #if canImport(UIKit)
    UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
    #endif
}

private struct KeyboardDismissToolbarModifier: ViewModifier {
    let doneTitle: String

    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button(doneTitle) {
                        dismissActiveKeyboard()
                    }
                    .font(.body.weight(.semibold))
                }
            }
    }
}

@MainActor
@ViewBuilder
public func notebookTextField(
    _ placeholder: String,
    text: Binding<String>,
    palette: NurseryPalette,
    axis: Axis = .vertical
) -> some View {
    let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
    TextField(
        "",
        text: text,
        prompt: Text(placeholder).foregroundStyle(palette.secondaryText),
        axis: axis
    )
    .lineLimit(axis == .horizontal ? 1...1 : 1...3)
    .submitLabel(axis == .horizontal ? .done : .return)
    .onSubmit {
        if axis == .horizontal {
            dismissActiveKeyboard()
        }
    }
    .textFieldStyle(.plain)
    .foregroundStyle(palette.primaryText)
    .padding(NotebookSpacing.sm)
    .frame(minHeight: NotebookSpacing.minHitTarget)
    .background(shape.fill(palette.elevatedSurface))
    .overlay(shape.stroke(palette.border, lineWidth: 1))
}

extension View {
    public func keyboardDismissible(doneTitle: String) -> some View {
        modifier(KeyboardDismissToolbarModifier(doneTitle: doneTitle))
    }

    public func nurseryCard(
        palette: NurseryPalette,
        cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius,
        strokeColor: Color? = nil
    ) -> some View {
        modifier(
            NurseryCardModifier(
                palette: palette,
                cornerRadius: cornerRadius,
                strokeColor: strokeColor
            )
        )
    }

    public func notebookLedgerSurface(
        palette: NurseryPalette,
        cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius,
        strokeColor: Color? = nil
    ) -> some View {
        modifier(
            NotebookLedgerSurfaceModifier(
                palette: palette,
                cornerRadius: cornerRadius,
                strokeColor: strokeColor
            )
        )
    }
}

/// Calm mascot-led working row replacing raw `ProgressView()` (`FD #7.11`, `ADR-024`).
public struct MascotWorkingRow: View {
    let status: String
    let palette: NurseryPalette
    var mascotSize: CGFloat = 40

    public init(status: String, palette: NurseryPalette, mascotSize: CGFloat = 40) {
        self.status = status
        self.palette = palette
        self.mascotSize = mascotSize
    }

    public var body: some View {
        HStack(spacing: NotebookSpacing.sm) {
            MascotView(
                state: palette.resolvedTheme == .night ? .sleeping : .resting,
                palette: palette,
                size: mascotSize
            )
            .accessibilityHidden(true)
            Text(status)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.sm)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
        .accessibilityElement(children: .combine)
    }
}

/// Calm inline confirmation banner rendered inside modal sheets or detail views.
public struct InlineSuccessBanner: View {
    let message: String
    let actionTitle: String?
    let palette: NurseryPalette
    let onAction: (() -> Void)?

    public init(
        message: String,
        actionTitle: String? = nil,
        palette: NurseryPalette,
        onAction: (() -> Void)? = nil
    ) {
        self.message = message
        self.actionTitle = actionTitle
        self.palette = palette
        self.onAction = onAction
    }

    public var body: some View {
        HStack(spacing: NotebookSpacing.xs) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(message)
                .font(.footnote.weight(.medium))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            if let actionTitle, let onAction {
                Button(actionTitle, action: onAction)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.accent)
            }
        }
        .padding(NotebookSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
    }
}
