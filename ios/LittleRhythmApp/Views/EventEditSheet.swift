import LittleRhythmCore
import SwiftUI

/// Sheet for adjusting an existing recorded feed, diaper, sleep, or tummy time observation.
public struct EventEditSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let event: BabyEvent

    @Environment(\.dismiss) private var dismiss
    @State private var draft: EventEditDraft
    @State private var refusedSaves = 0

    public init(store: AppStore, palette: NurseryPalette, event: BabyEvent) {
        self.store = store
        self.palette = palette
        self.event = event
        self._draft = State(initialValue: EventEditDraft(event: event))
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }
    private var volumeUnit: VolumeUnit { store.babyProfile.volumeUnit }

    private var maxAllowedDate: Date {
        store.currentNow.addingTimeInterval(TimeInterval(EventValidator.maxFutureSkewSeconds))
    }

    /// Decided by the saved entry, so the sheet keeps its layout when the method changes inside it.
    static func isBottle(_ event: BabyEvent) -> Bool {
        guard case .feed(let details) = event.payload else { return false }
        return details.method == .bottle
    }

    private var savedVolumeMl: Int? {
        guard case .feed(let details) = event.payload else { return nil }
        return details.volumeMl
    }

    /// What it was, and that the next one-tap bottle stays the same: an edit never changes the usual amount.
    /// Nothing when both amounts read the same on screen.
    private var bottleCaption: String? {
        guard let savedVolumeMl else { return nil }
        let original = formatted(savedVolumeMl)
        guard draft.volumeMl.map(formatted) != original else { return nil }
        let usual = Int(store.preferences.effectiveDefaultBottleVolumeMl.rounded())
        return l10n.bottleAmountChanged(from: original, usual: formatted(usual))
    }

    private func formatted(_ volumeMl: Int) -> String {
        SerbianFormatter.formatVolume(ml: volumeMl, unit: volumeUnit, locale: locale)
    }

    public var body: some View {
        NavigationStack {
            Group {
                if Self.isBottle(event) {
                    BottleEntryForm(
                        store: store, palette: palette, draft: $draft, occurredAt: $draft.occurredAtUtc,
                        caption: bottleCaption, startMl: savedVolumeMl, refusedSaves: refusedSaves
                    ) { saveButton }
                } else {
                    ScrollView {
                        sheetContent
                            .padding(.horizontal, NotebookSpacing.screenInset)
                            .padding(.vertical, NotebookSpacing.md)
                    }
                }
            }
            .background(palette.background)
            .navigationTitle(l10n.editTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(l10n.cancelAction) {
                        store.dismissError()
                        dismiss()
                    }
                    .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .onDisappear {
                store.dismissError()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private var sheetContent: some View {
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

            EventEditDateSection(
                isSleep: event.kind == .sleep,
                occurredAtUtc: $draft.occurredAtUtc,
                sleepEndedAtUtc: $draft.sleepEndedAtUtc,
                now: store.currentNow,
                maxAllowedDate: maxAllowedDate,
                stepMinutes: store.preferences.manualTimeStepMinutes,
                timeZone: store.currentTimeZone,
                l10n: l10n,
                palette: palette,
                haptics: store.haptics,
                hapticsEnabled: store.preferences.hapticsEnabled
            )

            kindSpecificSection

            EventEditNoteSection(noteDraft: $draft.noteDraft, locale: locale, palette: palette)

            saveButton
        }
    }

    @ViewBuilder
    private var kindSpecificSection: some View {
        switch event.kind {
        case .feed:
            EventEditFeedSection(
                draft: $draft,
                volumeUnit: volumeUnit,
                locale: locale,
                l10n: l10n,
                palette: palette
            )
        case .diaper:
            EventEditDiaperSection(
                diaperType: $draft.diaperType,
                stoolNote: $draft.stoolNote,
                locale: locale,
                l10n: l10n,
                palette: palette
            )
        case .sleep:
            EventEditSleepSection(
                sleepTags: $draft.sleepTags,
                locale: locale,
                l10n: l10n,
                palette: palette
            )
        case .tummyTime:
            EventEditTummyTimeSection(
                tummyDurationMinutes: $draft.tummyDurationMinutes,
                locale: locale,
                palette: palette
            )
        }
    }

    private var saveButton: some View {
        Button {
            Task {
                let payload = draft.buildPayload(for: event.kind)
                let didSave = await store.editEvent(
                    id: event.id,
                    occurredAtUtc: draft.occurredAtUtc,
                    payload: payload
                )
                if didSave { dismiss() } else { refusedSaves += 1 }
            }
        } label: {
            Text(l10n.saveAction)
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: 52
            )
        )
        .disabled(store.isSubmitting)
    }
}
