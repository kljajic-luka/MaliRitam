import LittleRhythmCore
import SwiftUI

/// Calm slide-up Undo banner (`Sačuvano` · `Poništi`) shown after durable commits or deletes.
/// Uses ADR-024 `appear` motion at its host container and never duplicates `AppStore`'s single
/// VoiceOver announcement or `NurseryHaptics` feedback.
struct UndoBannerView: View {
    let undoBanner: UndoBannerState
    let l10n: L10n
    let palette: NurseryPalette
    let onUndo: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isCreationState: Bool {
        switch undoBanner {
        case .created, .careCreated: return true
        case .deleted, .careDeleted: return false
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)

        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    statusHeader
                    undoButton
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    statusHeader
                    Spacer(minLength: NotebookSpacing.xs)
                    undoButton
                }
            }
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.xxs)
        .background(shape.fill(palette.elevatedSurface))
        .overlay(shape.stroke(palette.border, lineWidth: 1))
        .padding(.horizontal, NotebookSpacing.screenInset)
    }

    private var statusHeader: some View {
        HStack(spacing: NotebookSpacing.xs) {
            Image(systemName: isCreationState ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                .font(.subheadline.weight(.semibold))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)
            Text(l10n.undoBannerTitle(for: undoBanner))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var undoButton: some View {
        Button(action: onUndo) {
            Text(l10n.undoBannerActionTitle(for: undoBanner))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 48, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}
