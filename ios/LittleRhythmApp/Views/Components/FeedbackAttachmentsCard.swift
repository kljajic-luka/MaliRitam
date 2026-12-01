import LittleRhythmCore
import SwiftUI

struct FeedbackAttachmentsCard<UXHealthView: View>: View {
    let l10n: L10n
    let palette: NurseryPalette
    let previewText: String
    let isLoadingDiagnostics: Bool
    @Binding var includeAnonymousSummary: Bool
    @Binding var includeTechnicalDiagnostics: Bool
    @Binding var isPreviewExpanded: Bool
    @ViewBuilder let uxHealthView: () -> UXHealthView

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Toggle(l10n.feedbackAttachSummaryToggle, isOn: $includeAnonymousSummary)
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)

            Text(l10n.feedbackAttachSummaryCaption)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if includeAnonymousSummary {
                uxHealthView()
            }

            NotebookHairlineDivider(palette: palette)

            diagnosticsAttachmentSection

            NotebookHairlineDivider(palette: palette)

            previewDisclosureGroup
        }
        .motion(.select, value: includeAnonymousSummary)
        .nurseryCard(palette: palette)
    }

    private var diagnosticsAttachmentSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Toggle(l10n.feedbackAttachDiagnosticsToggle, isOn: $includeTechnicalDiagnostics)
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .accessibilityIdentifier("feedback.attachDiagnosticsToggle")

            Text(l10n.feedbackAttachDiagnosticsCaption)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            if includeTechnicalDiagnostics && isLoadingDiagnostics {
                HStack(spacing: NotebookSpacing.xs) {
                    ProgressView()
                        .tint(palette.accent)
                    Text(l10n.diagnosticsPreparingBundle)
                        .font(.caption)
                        .foregroundStyle(palette.secondaryText)
                }
            }
        }
    }

    private var previewDisclosureGroup: some View {
        DisclosureGroup(isExpanded: $isPreviewExpanded) {
            Group {
                if includeTechnicalDiagnostics {
                    ScrollView {
                        Text(previewText)
                            .font(.footnote)
                            .foregroundStyle(palette.primaryText)
                            .lineSpacing(3)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                    }
                    .frame(maxHeight: 260)
                } else {
                    Text(previewText)
                        .font(.footnote)
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                }
            }
            .padding(NotebookSpacing.sm)
            .background(
                RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                    .fill(palette.elevatedSurface)
            )
            .padding(.top, NotebookSpacing.xs)
        } label: {
            Text(l10n.feedbackPreviewToggleTitle)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
        }
        .tint(palette.accent)
        .motion(.appear, value: isPreviewExpanded)
    }
}
