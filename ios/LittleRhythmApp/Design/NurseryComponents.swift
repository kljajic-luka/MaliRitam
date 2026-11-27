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
            .fill(palette.border)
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
            .background(shape.fill(palette.surface))
            .overlay(shape.stroke(strokeColor ?? palette.border, lineWidth: 1))
            .clipShape(shape)
    }
}

/// Calm padded surface container.
public struct NurseryCardModifier: ViewModifier {
    let palette: NurseryPalette
    var cornerRadius: CGFloat = NotebookSpacing.surfaceCornerRadius
    var strokeColor: Color?

    public func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .padding(NotebookSpacing.md)
            .background(shape.fill(palette.surface))
            .overlay(shape.stroke(strokeColor ?? palette.border, lineWidth: 1))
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
    .lineLimit(1...3)
    .textFieldStyle(.plain)
    .foregroundStyle(palette.primaryText)
    .padding(NotebookSpacing.sm)
    .frame(minHeight: NotebookSpacing.minHitTarget)
    .background(shape.fill(palette.elevatedSurface))
    .overlay(shape.stroke(palette.border, lineWidth: 1))
}

extension View {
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
