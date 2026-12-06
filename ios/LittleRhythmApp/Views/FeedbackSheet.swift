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
    @Environment(\.motionClock) private var clock

    @State private var selectedTopic: FeedbackTopic?
    @State private var optionalNote: String = ""
    @State private var includeAnonymousSummary: Bool = false
    @State private var includeTechnicalDiagnostics: Bool = false
    @State private var isPreviewExpanded: Bool = false
    @State private var copiedConfirmation: Bool = false
    @State private var copyHapticCount: Int = 0
    @State private var copyResetTask: Task<Void, Never>?
    @State private var cachedSummary: AnonymousFeatureSummary?
    @State private var cachedDiagnosticsBundle: String?
    @State private var isLoadingDiagnostics: Bool = false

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
            locale: locale,
            diagnosticsBundle: includeTechnicalDiagnostics ? cachedDiagnosticsBundle : nil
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
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .task {
                cachedSummary = store.buildAnonymousFeatureSummary()
                await store.dismissHomeFeedbackPrompt()
            }
            .task(id: includeTechnicalDiagnostics) {
                cachedDiagnosticsBundle = nil
                guard includeTechnicalDiagnostics else {
                    isLoadingDiagnostics = false
                    return
                }
                isLoadingDiagnostics = true
                let loaded = await store.prepareZeroPIIDiagnosticBundle()
                guard !Task.isCancelled else { return }
                cachedDiagnosticsBundle = loaded
                isLoadingDiagnostics = false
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
        }
    }

    private func anonymousSummarySection(previewText: String) -> some View {
        FeedbackAttachmentsCard(
            l10n: l10n,
            palette: palette,
            previewText: previewText,
            isLoadingDiagnostics: isLoadingDiagnostics,
            includeAnonymousSummary: $includeAnonymousSummary,
            includeTechnicalDiagnostics: $includeTechnicalDiagnostics,
            isPreviewExpanded: $isPreviewExpanded,
            uxHealthView: { uxHealthSnapshotBox }
        )
    }

    private var uxHealthSnapshotBox: some View {
        let uxHealthText = FeedbackMessageBuilder.uxHealthLine(resolvedSummary.uxFriction, locale: locale)
        return VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.feedbackUxHealthPreviewTitle)
                .calmCaption(weight: .semibold)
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

    private func actionButtonsSection(messageText: String) -> some View {
        VStack(spacing: NotebookSpacing.sm) {
            ShareLink(item: messageText) {
                Label {
                    Text(l10n.feedbackShareAction)
                } icon: {
                    Image(systemName: "square.and.arrow.up")
                        .font(.headline.weight(.semibold))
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
            .disabled(includeTechnicalDiagnostics && isLoadingDiagnostics)

            Button {
                copyFeedbackMessage(messageText)
            } label: {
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
            .disabled(includeTechnicalDiagnostics && isLoadingDiagnostics)
            .motion(.select, value: copiedConfirmation)
            .haptic(.selection, trigger: copyHapticCount)
        }
    }

    @ViewBuilder
    private var feedbackBoardLinkSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            if let boardURL = store.feedbackBoardURL {
                NightSafeLink(url: boardURL, title: l10n.feedbackBoardLinkTitle, palette: palette, l10n: l10n) {
                    HStack(spacing: NotebookSpacing.xs) {
                        Text(l10n.feedbackBoardLinkTitle)
                            .calmCaption()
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
                    .contentShape(Rectangle())
                }
            }

            if let privacyURL = LittleRhythmPublicLinks.privacyPolicyURL {
                NightSafeLink(
                    url: privacyURL,
                    title: l10n.settingsPrivacyPolicyLink,
                    detail: l10n.feedbackPrivacyRetentionNote,
                    palette: palette,
                    l10n: l10n
                ) {
                    HStack(spacing: NotebookSpacing.xs) {
                        Text("\(l10n.feedbackPrivacyRetentionNote) \(l10n.settingsPrivacyPolicyLink)")
                            .calmCaption()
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
                    .contentShape(Rectangle())
                }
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
