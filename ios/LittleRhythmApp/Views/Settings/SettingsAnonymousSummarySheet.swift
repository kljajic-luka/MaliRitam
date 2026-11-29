import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Full plain-text preview sheet shown before copying or sharing the zero-PII anonymous summary (`16.12`).
public struct SettingsAnonymousSummarySheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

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

    private var summaryPlainText: String {
        let summary = cachedSummary ?? store.buildAnonymousFeatureSummary()
        let footer = store.buildFeedbackDeviceFooter(
            dynamicTypeSize: dynamicTypeSize,
            reduceMotion: reduceMotion,
            resolvedTheme: palette.resolvedTheme
        )
        return FeedbackMessageBuilder.formatStandaloneAnonymousSummary(
            summary,
            deviceFooter: footer,
            locale: locale
        )
    }

    public var body: some View {
        let plainText = summaryPlainText

        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    Text(l10n.settingsAnonymousSummaryNotice)
                        .font(.footnote)
                        .foregroundStyle(palette.secondaryText)
                        .lineSpacing(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(plainText)
                        .font(.footnote.monospaced())
                        .foregroundStyle(palette.primaryText)
                        .lineSpacing(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                        .padding(NotebookSpacing.md)
                        .background(
                            RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                                .fill(palette.surface)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                                .stroke(palette.border, lineWidth: 0.5)
                        )
                        .accessibilityIdentifier("settings.anonymousSummary.preview")

                    Button {
                        copySummary(plainText)
                    } label: {
                        Label {
                            Text(
                                copiedConfirmation
                                    ? l10n.settingsAnonymousSummaryCopied
                                    : l10n.settingsAnonymousSummaryCopyAction
                            )
                        } icon: {
                            Image(systemName: copiedConfirmation ? "checkmark" : "doc.on.doc")
                                .font(.headline.weight(.semibold))
                                .contentTransition(
                                    reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer)
                                )
                        }
                        .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(
                        NurseryPrimaryButtonStyle(
                            backgroundColor: palette.accent,
                            foregroundColor: palette.onAccentText,
                            minHeight: NotebookSpacing.actionRowMinHeight
                        )
                    )
                    .motion(.select, value: copiedConfirmation)
                    .haptic(.selection, trigger: copyHapticCount)
                    .accessibilityIdentifier("settings.anonymousSummary.copyButton")

                    ShareLink(item: plainText) {
                        Label(l10n.settingsAnonymousSummaryShareAction, systemImage: "square.and.arrow.up")
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette,
                            minHeight: NotebookSpacing.actionRowMinHeight,
                            foregroundColor: palette.accent
                        )
                    )
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.settingsAnonymousSummarySheetTitle)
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
            }
            .onDisappear {
                copyResetTask?.cancel()
                copyResetTask = nil
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private func copySummary(_ text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #endif
        copiedConfirmation = true
        copyHapticCount += 1
        store.announceAnonymousSummaryCopied()
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2.5))
            guard !Task.isCancelled else { return }
            copiedConfirmation = false
        }
    }
}
