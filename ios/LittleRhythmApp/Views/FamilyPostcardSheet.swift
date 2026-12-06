import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Bilingual privacy-safe share sheet (`ADR-027`) supporting transparent `"Ritam Sticker"` PNG,
/// matte 4:5 `"Ritam Razglednica"` PNG, and sparse 24h / selected-day plain-text summary.
public struct FamilyPostcardSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    private let initialDayOverride: RhythmDaySummary?

    @Environment(\.dismiss) private var dismiss

    @State private var selectedFormat: RitamExportFormat
    @State private var exportTheme: ResolvedTheme
    @State private var stickerIncludeCounts = false
    @State private var postcardIncludeCounts = true
    @State private var includeNickname = false
    @State private var snapshot: FamilyPostcardSnapshot?
    @State private var copiedConfirmation = false
    @State private var copyHapticCount = 0
    @State private var keepsakeBloomHapticCount = 0
    @State private var copyResetTask: Task<Void, Never>?
    @State private var renderTask: Task<Void, Never>?
    @State private var isRenderingVisual = false
    @State private var showWaitingMascot = false
    @State private var shareFileURL: URL?

    public init(
        store: AppStore,
        palette: NurseryPalette,
        initialDay: RhythmDaySummary? = nil,
        initialFormat: RitamExportFormat? = nil
    ) {
        self.store = store
        self.palette = palette
        self.initialDayOverride = initialDay ?? store.pendingPostcardDay
        let resolvedFormat = initialFormat ?? store.preferences.lastPostcardFormat ?? store.pendingPostcardFormat
        _selectedFormat = State(initialValue: resolvedFormat)
        _exportTheme = State(initialValue: palette.resolvedTheme)
        _stickerIncludeCounts = State(initialValue: store.preferences.stickerIncludeCounts ?? false)
        _postcardIncludeCounts = State(initialValue: store.preferences.postcardIncludeCounts ?? true)
        _includeNickname = State(initialValue: store.preferences.postcardIncludeNickname ?? false)
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    private var activeNickname: String? {
        let candidate = store.babyProfile.nickname ?? store.preferences.optionalBabyNickname
        guard let trimmed = candidate?.trimmingCharacters(in: .whitespacesAndNewlines), !trimmed.isEmpty else {
            return nil
        }
        return trimmed
    }

    private var activeVisualDay: RhythmDaySummary? {
        initialDayOverride ?? store.rhythmDays.first(where: \.hasAnyRecords) ?? store.rhythmDays.first
    }

    private var hasVisualData: Bool { activeVisualDay?.hasAnyRecords ?? false }

    private var activeExportPayload: RitamExportPayload? {
        guard let day = activeVisualDay else { return nil }
        let includeCounts = (selectedFormat == .sticker) ? stickerIncludeCounts : postcardIncludeCounts
        let options = RitamExportOptions(
            format: selectedFormat,
            theme: exportTheme,
            includeCounts: includeCounts,
            includeNickname: selectedFormat == .postcard ? includeNickname : false
        )
        return RitamExportBuilder.build(
            day: day,
            babyProfile: store.babyProfile,
            timeZone: store.currentTimeZone,
            locale: locale,
            options: options
        )
    }

    private var formattedPostcardText: String {
        let anchorDate = initialDayOverride?.date ?? store.currentNow
        let historicalDay = initialDayOverride.flatMap { $0.dayIndex > 0 ? $0.date : nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = store.currentTimeZone
        let snapshotNow = historicalDay.flatMap { calendar.dateInterval(of: .day, for: $0)?.end } ?? store.currentNow
        let events = historicalDay == nil ? store.history : store.history.filter { $0.occurredAtUtc < snapshotNow }
        let activeSnapshot =
            snapshot
            ?? FamilyPostcardSnapshot.build(
                events: events, activeSleep: historicalDay == nil ? store.home.activeSleep : nil,
                now: snapshotNow, monotonic: store.currentMonotonicSample()
            )
        let ageLabel = store.babyProfile.birthDateIso.flatMap {
            SerbianFormatter.formatWorldDayLabel(
                birthDateIso: $0, now: anchorDate, timeZone: store.currentTimeZone, locale: locale
            )
        }
        return FamilyPostcardFormatter.format(
            snapshot: activeSnapshot,
            locale: locale,
            volumeUnit: store.babyProfile.volumeUnit,
            optionalNickname: includeNickname ? activeNickname : nil,
            optionalAgeLabel: ageLabel
        )
    }

    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                    if let errorMessage = store.lastErrorMessage {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                    }
                    formatPicker
                    if selectedFormat == .text {
                        PostcardTextContentView(
                            messageText: formattedPostcardText,
                            activeNickname: activeNickname,
                            includeNickname: $includeNickname,
                            copiedConfirmation: copiedConfirmation,
                            copyHapticCount: copyHapticCount,
                            l10n: l10n,
                            palette: palette
                        ) {
                            #if canImport(UIKit)
                            UIPasteboard.general.string = formattedPostcardText
                            #endif
                            markCopied()
                        }
                    } else {
                        visualContentSection
                    }
                }
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.vertical, NotebookSpacing.md)
            }
            .background(palette.background)
            .navigationTitle(l10n.screenPostcardTitle)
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
                if initialDayOverride == nil, let generated = await store.generateFamilyPostcard() {
                    snapshot = generated.snapshot
                }
            }
            .onDisappear {
                copyResetTask?.cancel()
                renderTask?.cancel()
                DatabaseLocator.purgeVisualExportTempFiles()
                store.pendingPostcardDay = nil
                store.pendingPostcardFormat = .postcard
            }
            #if canImport(UIKit)
            .sheet(
                isPresented: Binding(get: { shareFileURL != nil }, set: { if !$0 { shareFileURL = nil } })
            ) {
                if let fileURL = shareFileURL {
                    ActivityShareSheet(items: [fileURL], colorScheme: palette.colorScheme) {
                        shareFileURL = nil
                        DatabaseLocator.purgeVisualExportTempFiles()
                    }
                }
            }
            #endif
        }
        .preferredColorScheme(palette.colorScheme)
    }
}

extension FamilyPostcardSheet {
    private var formatPicker: some View {
        Picker("", selection: $selectedFormat) {
            Text(l10n.postcardFormatSticker).tag(RitamExportFormat.sticker).accessibilityIdentifier(
                "postcard.format.sticker")
            Text(l10n.postcardFormatPostcard).tag(RitamExportFormat.postcard).accessibilityIdentifier(
                "postcard.format.postcard")
            Text(l10n.postcardFormatText).tag(RitamExportFormat.text).accessibilityIdentifier("postcard.format.text")
        }
        .pickerStyle(.segmented).labelsHidden().accessibilityLabel(l10n.postcardFormatPickerLabel)
        .onChange(of: selectedFormat) { _, newValue in
            Task { await store.recordPostcardPreferences(format: newValue) }
        }
        .onChange(of: stickerIncludeCounts) { _, newValue in
            Task { await store.recordPostcardPreferences(stickerIncludeCounts: newValue) }
        }
        .onChange(of: postcardIncludeCounts) { _, newValue in
            Task { await store.recordPostcardPreferences(postcardIncludeCounts: newValue) }
        }
        .onChange(of: includeNickname) { _, newValue in
            Task { await store.recordPostcardPreferences(postcardIncludeNickname: newValue) }
        }
    }

    @ViewBuilder
    private var visualContentSection: some View {
        if let payload = activeExportPayload {
            PostcardVisualPreviewCard(
                payload: payload,
                selectedFormat: selectedFormat,
                exportTheme: exportTheme,
                showWaitingMascot: showWaitingMascot,
                accessibilitySummary: visualPreviewAccessibilitySummary(payload: payload),
                palette: palette
            )
            PostcardVisualControlsCard(
                selectedFormat: selectedFormat,
                exportTheme: $exportTheme,
                stickerIncludeCounts: $stickerIncludeCounts,
                postcardIncludeCounts: $postcardIncludeCounts,
                includeNickname: $includeNickname,
                activeNickname: activeNickname,
                l10n: l10n,
                palette: palette
            )
            if !hasVisualData {
                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                    Text(l10n.postcardVisualEmptyNote)
                        .font(.footnote).foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    Button {
                        dismiss()
                    } label: {
                        Text(l10n.closeAction)
                            .frame(maxWidth: .infinity, alignment: .center)
                    }
                    .buttonStyle(
                        NotebookSecondaryActionRowStyle(
                            palette: palette, minHeight: NotebookSpacing.minHitTarget, foregroundColor: palette.accent
                        )
                    )
                    .accessibilityIdentifier("postcard.empty.close")
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .nurseryCard(palette: palette)
            }
            Text(l10n.postcardVisualPrivacyNote)
                .font(.footnote).foregroundStyle(palette.secondaryText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(NotebookSpacing.md)
                .background(
                    RoundedRectangle(cornerRadius: NotebookSpacing.surfaceCornerRadius, style: .continuous)
                        .fill(palette.elevatedSurface)
                )
            visualActions(payload: payload)
        }
    }

    private func visualActions(payload: RitamExportPayload) -> some View {
        VStack(spacing: NotebookSpacing.sm) {
            Button {
                triggerVisualExport(payload: payload, copyOnly: false)
            } label: {
                Label(
                    selectedFormat == .sticker ? l10n.postcardShareStickerAction : l10n.postcardShareAction,
                    systemImage: "square.and.arrow.up"
                )
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent, foregroundColor: palette.onAccentText,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .disabled(!hasVisualData || isRenderingVisual)
            .accessibilityIdentifier("postcard.action.shareImage")

            Button {
                triggerVisualExport(payload: payload, copyOnly: true)
            } label: {
                Label(
                    copiedConfirmation
                        ? l10n.postcardCopiedConfirmation
                        : (selectedFormat == .sticker ? l10n.postcardCopyStickerAction : l10n.postcardCopyImageAction),
                    systemImage: copiedConfirmation ? "checkmark" : "doc.on.doc"
                )
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette, minHeight: NotebookSpacing.actionRowMinHeight, foregroundColor: palette.accent
                )
            )
            .disabled(!hasVisualData || isRenderingVisual)
            .motion(.select, value: copiedConfirmation)
            .accessibilityIdentifier("postcard.action.copyImage")
        }
        .haptic(.keepsakeBloom, trigger: keepsakeBloomHapticCount)
    }

    private func triggerVisualExport(payload: RitamExportPayload, copyOnly: Bool) {
        renderTask?.cancel()
        isRenderingVisual = true
        showWaitingMascot = false

        renderTask = Task { @MainActor in
            let waitingTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(300))
                if !Task.isCancelled && isRenderingVisual { showWaitingMascot = true }
            }
            defer {
                waitingTask.cancel()
                isRenderingVisual = false
                showWaitingMascot = false
            }
            await Task.yield()
            guard let pngData = RitamExportRenderer.renderPNG(payload: payload) else {
                store.lastErrorMessage = l10n.postcardRenderError
                return
            }
            if copyOnly {
                RitamExportRenderer.copyTransparentPNG(pngData)
                keepsakeBloomHapticCount += 1
                markCopied(fireSelectionHaptic: false)
            } else {
                do {
                    shareFileURL = try RitamExportRenderer.writeTemporarySharePNG(
                        pngData, dateKey: payload.dateKey, format: payload.format
                    )
                    keepsakeBloomHapticCount += 1
                } catch {
                    DiagnosticsManager.shared.logError(.storage, operation: "writeTemporarySharePNG", error: error)
                    store.lastErrorMessage = l10n.errorMessage(for: error)
                }
            }
        }
    }

    private func markCopied(fireSelectionHaptic: Bool = true) {
        copiedConfirmation = true
        if fireSelectionHaptic { copyHapticCount += 1 }
        copyResetTask?.cancel()
        copyResetTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            if !Task.isCancelled { copiedConfirmation = false }
        }
    }

    private func visualPreviewAccessibilitySummary(payload: RitamExportPayload) -> String {
        let formatLabel = selectedFormat == .sticker ? l10n.postcardFormatSticker : l10n.postcardFormatPostcard
        let dayLabel = SerbianFormatter.formatDayHeading(
            for: payload.dateKey, now: store.currentNow, timeZone: store.currentTimeZone, locale: locale
        )
        var parts = [formatLabel, dayLabel]
        if let headline = payload.headlineLine { parts.append(headline) }
        if let counts = payload.countsLine {
            parts.append(counts)
        } else if let day = activeVisualDay, day.hasAnyRecords {
            if !day.sleepArcs.isEmpty {
                parts.append("\(l10n.actionSleep): \(RhythmDayFormatters.sleepSummaryText(for: day, locale: locale))")
            }
            if day.feedCount > 0 {
                parts.append(RhythmDayFormatters.feedSummaryText(for: day, locale: locale))
            }
        } else {
            parts.append(l10n.rhythmClockNoRecordsShort)
        }
        return parts.joined(separator: ", ")
    }
}
