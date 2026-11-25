import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Warm, 15-second, zero-login, 100% offline-safe feedback sheet using native iOS ShareLink.
/// Keeps `"Data Not Collected"`, zero third-party SDKs, and Quiet Bedside Notebook calm intact.
public struct FeedbackSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var selectedTopic: FeedbackTopic?
    @State private var optionalNote: String = ""
    @State private var includeAnonymousSummary: Bool = false
    @State private var isPreviewExpanded: Bool = false
    @State private var copiedConfirmation: Bool = false
    @State private var copyResetTask: Task<Void, Never>?
    @State private var cachedSummary: AnonymousFeatureSummary?

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var resolvedSummary: AnonymousFeatureSummary {
        cachedSummary ?? store.buildAnonymousFeatureSummary()
    }

    private var shareableMessageText: String {
        FeedbackMessageBuilder.buildMessage(
            topic: selectedTopic,
            userNote: optionalNote,
            includeSummary: includeAnonymousSummary,
            summary: resolvedSummary,
            locale: locale
        )
    }

    public var body: some View {
        let messageText = shareableMessageText

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    makerReassuranceCard
                    topicPickerSection
                    optionalNoteSection
                    anonymousSummarySection(previewText: messageText)
                    actionButtonsSection(messageText: messageText)
                    feedbackBoardLinkSection
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.feedbackSheetTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                }
            }
            .task {
                cachedSummary = store.buildAnonymousFeatureSummary()
                await store.dismissHomeFeedbackPrompt()
            }
            .onChange(of: includeAnonymousSummary) { _, isIncluded in
                if isIncluded {
                    cachedSummary = store.buildAnonymousFeatureSummary()
                }
            }
            .onDisappear {
                copyResetTask?.cancel()
                copyResetTask = nil
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }
}

// MARK: - Sections

extension FeedbackSheet {
    private var makerReassuranceCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.feedbackMakerHeaderTitle)
                .font(.headline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(l10n.feedbackMakerHeaderBody)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
    }

    private var topicPickerSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.feedbackTopicSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    ForEach(FeedbackTopic.allCases) { topic in
                        topicChip(topic)
                    }
                }
            } else {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: NotebookSpacing.xs),
                        GridItem(.flexible(), spacing: NotebookSpacing.xs),
                    ],
                    spacing: NotebookSpacing.xs
                ) {
                    ForEach(FeedbackTopic.allCases) { topic in
                        topicChip(topic)
                    }
                }
            }
        }
    }

    private func topicChip(_ topic: FeedbackTopic) -> some View {
        let isSelected = selectedTopic == topic
        return Button {
            selectedTopic = isSelected ? nil : topic
        } label: {
            Text(l10n.feedbackTopicTitle(topic))
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: isSelected,
                accent: palette.accent
            )
        )
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var optionalNoteSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.feedbackNoteSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            notebookTextField(
                l10n.feedbackNotePlaceholder,
                text: $optionalNote,
                palette: palette,
                axis: .horizontal
            )
        }
    }

    private func anonymousSummarySection(previewText: String) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Toggle(l10n.feedbackAttachSummaryToggle, isOn: $includeAnonymousSummary)
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)

            Text(l10n.feedbackAttachSummaryCaption)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            NotebookHairlineDivider(palette: palette)

            DisclosureGroup(isExpanded: $isPreviewExpanded) {
                Text(previewText)
                    .font(.footnote)
                    .foregroundStyle(palette.primaryText)
                    .lineSpacing(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .padding(NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: 10, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .padding(.top, NotebookSpacing.xs)
            } label: {
                Text(l10n.feedbackPreviewToggleTitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
            }
            .tint(palette.accent)
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: isPreviewExpanded)
        }
        .nurseryCard(palette: palette)
    }

    private func actionButtonsSection(messageText: String) -> some View {
        VStack(spacing: NotebookSpacing.sm) {
            ShareLink(item: messageText) {
                Label(l10n.feedbackShareAction, systemImage: "square.and.arrow.up")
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

            Button {
                copyFeedbackMessage(messageText)
            } label: {
                Label(
                    copiedConfirmation ? l10n.feedbackCopiedConfirmation : l10n.feedbackCopyAction,
                    systemImage: copiedConfirmation ? "checkmark" : "doc.on.doc"
                )
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.accent
                )
            )
            .animation(reduceMotion ? nil : .easeInOut(duration: 0.2), value: copiedConfirmation)
        }
    }

    @ViewBuilder
    private var feedbackBoardLinkSection: some View {
        if let boardURL = store.feedbackBoardURL {
            Link(destination: boardURL) {
                HStack(spacing: NotebookSpacing.xs) {
                    Text(l10n.feedbackBoardLinkTitle)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: NotebookSpacing.xs)
                    Image(systemName: "arrow.up.right")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)
                }
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                .padding(.horizontal, NotebookSpacing.xs)
            }
        }
    }

    private func copyFeedbackMessage(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #endif
        copiedConfirmation = true
        store.announceFeedbackCopied()
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            copiedConfirmation = false
        }
    }
}
