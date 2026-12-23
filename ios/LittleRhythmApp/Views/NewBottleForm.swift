import LittleRhythmCore
import SwiftUI

/// What holding the feeding pad opens with formula feeding (`FD #32`, Q11): one new bottle on the usual amount,
/// so the usual bottle is still one tap, on Save.
struct NewBottleForm: View {
    let store: AppStore
    let palette: NurseryPalette
    let onSaved: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var draft: EventEditDraft
    /// `nil` runs with the clock, so a bottle saved a few minutes later gets the time of Save.
    @State private var pickedTime: Date?
    @State private var didSave = false
    @State private var refusedSaves = 0
    private let usualMl: Int

    init(store: AppStore, palette: NurseryPalette, onSaved: @escaping () -> Void) {
        self.store = store
        self.palette = palette
        self.onSaved = onSaved
        self.usualMl = Int(store.preferences.effectiveDefaultBottleVolumeMl.rounded())
        self._draft = State(initialValue: EventEditDraft(newBottleMl: usualMl, at: store.currentNow))
    }

    private var occurredAt: Binding<Date> {
        Binding(
            get: { pickedTime ?? store.currentNow },
            set: { date in
                let now = store.currentNow
                let isNow =
                    BackfillScrubberMath.isWithinScrubberWindow(date, now: now)
                    && BackfillScrubberMath.minutesAgo(for: date, now: now) == 0
                pickedTime = isNow ? nil : date
            }
        )
    }

    var body: some View {
        // The time row follows the clock while the sheet is open.
        TimelineView(.everyMinute) { _ in
            BottleEntryForm(
                store: store, palette: palette, draft: $draft, occurredAt: occurredAt,
                caption: store.nextBottleCaption(for: draft.volumeMl), startMl: usualMl,
                refusedSaves: refusedSaves
            ) {
                SaveMomentButton(
                    title: store.l10n.saveAction, palette: palette, idleSymbol: nil,
                    isDisabled: store.isSubmitting || didSave,
                    onCommit: { await save() }, onCommittedDismiss: { dismiss() }
                )
                .accessibilityIdentifier("feed.sheet.saveDetails")
            }
            .disabled(store.isSubmitting || didSave)
        }
    }

    @MainActor
    private func save() async -> Bool {
        dismissActiveKeyboard()
        guard case .feed(let details) = draft.buildPayload(for: .feed) else { return false }
        didSave = await store.logFeed(offset: pickedTime.map(QuickTimeOffset.custom) ?? .now, details: details)
        if didSave { onSaved() } else { refusedSaves += 1 }
        return didSave
    }
}

extension AppStore {
    /// Saving a new bottle sets the usual amount. Says so while it still differs on screen.
    func nextBottleCaption(for volumeMl: Int?) -> String? {
        guard let volumeMl else { return nil }
        let (next, usual) = (
            UserPreferences.clampedBottleVolumeMl(Double(volumeMl)), preferences.effectiveDefaultBottleVolumeMl
        )
        let texts = [next, usual].map {
            SerbianFormatter.formatVolume(
                ml: Int($0.rounded()), unit: babyProfile.volumeUnit, locale: preferences.preferredLocale)
        }
        return texts[0] == texts[1] ? nil : l10n.bottleAmountNext(texts[0])
    }
}
