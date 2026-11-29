import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Warm, 15-second, zero-login, 100% offline-safe "Note to the maker" sheet using native iOS ShareLink.
/// Keeps `"Data Not Collected"`, opt-in full-preview device footer (`16.11`), and Quiet Bedside Notebook calm intact.
public struct FeedbackSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var selectedTopic: FeedbackTopic?
    @State private var optionalNote: String = ""
    @State private var includeDeviceFooter: Bool = false
    @State private var includeAnonymousSummary: Bool = false
    @State private var isPreviewExpanded: Bool = false
    @State private var copiedConfirmation: Bool = false
    @State private var copyHapticCount: Int = 0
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

    private var currentDeviceFooter: FeedbackDeviceFooter {
        store.buildFeedbackDeviceFooter(
            dynamicTypeSize: dynamicTypeSize,
            reduceMotion: reduceMotion,
            resolvedTheme: palette.resolvedTheme
        )
    }

    private var shareableMessageText: String {
        FeedbackMessageBuilder.buildMessage(
            topic: selectedTopic,
            userNote: optionalNote,
            includeSummary: includeAnonymousSummary,
            summary: resolvedSummary,
            includeDeviceFooter: includeDeviceFooter,
            deviceFooter: currentDeviceFooter,
            locale: locale
        )
    }

    public var body: some View {
        let messageText = shareableMessageText
        let deviceFooterText = FeedbackMessageBuilder.formatDeviceFooter(currentDeviceFooter, locale: locale)

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    makerReassuranceCard
                    topicPickerSection
                    optionalNoteSection
                    FeedbackDeviceFooterSection(
                        l10n: l10n,
                        palette: palette,
                        deviceFooterText: deviceFooterText,
                        includeDeviceFooter: $includeDeviceFooter
                    )
                    anonymousSummarySection(previewText: messageText)
                    FeedbackActionButtonsSection(
                        l10n: l10n,
                        palette: palette,
                        messageText: messageText,
                        copiedConfirmation: copiedConfirmation,
                        copyHapticCount: copyHapticCount
                    ) {
                        copyFeedbackMessage(messageText)
                    }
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
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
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

extension FeedbackSheet {
    private var makerReassuranceCard: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.feedbackMakerHeaderTitle)
                .titleRounded(.headline)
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
                .titleRounded(.subheadline)
                .foregroundStyle(palette.secondaryText)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    ForEach(FeedbackTopic.allCases) { topic in topicChip(topic) }
                }
            } else {
                LazyVGrid(
                    columns: [
                        GridItem(.flexible(), spacing: NotebookSpacing.xs),
                        GridItem(.flexible(), spacing: NotebookSpacing.xs),
                    ],
                    spacing: NotebookSpacing.xs
                ) {
                    ForEach(FeedbackTopic.allCases) { topic in topicChip(topic) }
                }
            }
        }
        .haptic(.selection, trigger: selectedTopic)
    }

    private func topicChip(_ topic: FeedbackTopic) -> some View {
        let isSelected = selectedTopic == topic
        return Button {
            let resolved = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
            withAnimation(resolved.animation) {
                selectedTopic = isSelected ? nil : topic
            }
        } label: {
            Text(l10n.feedbackTopicTitle(topic)).frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: isSelected, accent: palette.accent))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var optionalNoteSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.feedbackNoteSectionTitle)
                .titleRounded(.subheadline)
                .foregroundStyle(palette.secondaryText)

            notebookTextField(l10n.feedbackNotePlaceholder, text: $optionalNote, palette: palette, axis: .horizontal)
                .accessibilityLabel(l10n.feedbackNoteSectionTitle)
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

            if includeAnonymousSummary { uxHealthSnapshotBox }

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
        .motion(.select, value: includeAnonymousSummary)
        .nurseryCard(palette: palette)
    }

    private var uxHealthSnapshotBox: some View {
        let uxHealthText = FeedbackMessageBuilder.uxHealthLine(resolvedSummary.uxFriction, locale: locale)
        return VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.feedbackUxHealthPreviewTitle)
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(uxHealthText)
                .font(.footnote)
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
                .lineSpacing(2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.sm)
        .background(
            RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                .fill(palette.elevatedSurface)
        )
        .accessibilityIdentifier("feedback.uxHealthLine")
        .transition(reduceMotion ? .opacity : .opacity.combined(with: .move(edge: .top)))
    }

    @ViewBuilder
    private var feedbackBoardLinkSection: some View {
        if let boardURL = store.feedbackBoardURL {
            Link(destination: boardURL) {
                HStack(spacing: NotebookSpacing.xs) {
                    Text(l10n.feedbackBoardLinkTitle)
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: NotebookSpacing.xs)
                    Image(systemName: "arrow.up.right")
                        .font(.footnote.weight(.regular))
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
        copyHapticCount += 1
        store.announceFeedbackCopied()
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            copiedConfirmation = false
        }
    }
}
