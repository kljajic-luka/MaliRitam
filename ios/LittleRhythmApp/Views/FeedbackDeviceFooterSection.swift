import LittleRhythmCore
import SwiftUI

/// Opt-in zero-PII device footer toggle, full verbatim preview, and share/copy action buttons for `FeedbackSheet` (`16.11`).
struct FeedbackDeviceFooterSection: View {
    let l10n: L10n
    let palette: NurseryPalette
    let deviceFooterText: String
    @Binding var includeDeviceFooter: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Toggle(l10n.feedbackAttachDeviceFooterToggle, isOn: $includeDeviceFooter)
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .accessibilityIdentifier("feedback.deviceFooter.toggle")

            Text(l10n.feedbackAttachDeviceFooterCaption)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if includeDeviceFooter {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    Text(l10n.feedbackDeviceFooterPreviewTitle)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(deviceFooterText)
                        .font(.footnote.monospaced())
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
                .padding(NotebookSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
                .accessibilityIdentifier("feedback.deviceFooter.preview")
                .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
            }
        }
        .motion(.select, value: includeDeviceFooter)
        .nurseryCard(palette: palette)
    }
}

/// ShareLink + Copy action stack for `FeedbackSheet`.
struct FeedbackActionButtonsSection: View {
    let l10n: L10n
    let palette: NurseryPalette
    let messageText: String
    let copiedConfirmation: Bool
    let copyHapticCount: Int
    let onCopy: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: NotebookSpacing.sm) {
            ShareLink(item: messageText) {
                Label {
                    Text(l10n.feedbackShareAction)
                } icon: {
                    Image(systemName: "square.and.arrow.up").font(.headline.weight(.semibold))
                }
                .font(.headline.weight(.semibold))
                .foregroundStyle(palette.onAccentText)
                .multilineTextAlignment(.center)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                        .fill(palette.accent)
                )
            }
            .buttonStyle(PressableButtonStyle())

            Button(action: onCopy) {
                Label {
                    Text(copiedConfirmation ? l10n.feedbackCopiedConfirmation : l10n.feedbackCopyAction)
                } icon: {
                    Image(systemName: copiedConfirmation ? "checkmark" : "doc.on.doc")
                        .font(.headline.weight(.semibold))
                        .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.accent
                )
            )
            .motion(.select, value: copiedConfirmation)
            .haptic(.selection, trigger: copyHapticCount)
        }
    }
}
