import LittleRhythmCore
import SwiftUI

/// Native grouped Comfort & Privacy section inside Settings.
struct SettingsComfortPrivacySection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let resetRevision: Int

    @State private var caregiverNameDraft: String

    init(store: AppStore, palette: NurseryPalette, resetRevision: Int) {
        self.store = store
        self.palette = palette
        self.resetRevision = resetRevision
        self._caregiverNameDraft = State(initialValue: store.preferences.optionalCaregiverName ?? "")
    }

    private var l10n: L10n { store.l10n }

    var body: some View {
        Section {
            preferenceToggle(l10n.settingsHapticsToggle, keyPath: \.hapticsEnabled)
            preferenceToggle(l10n.settingsBrainInsightsToggle, keyPath: \.brainInsightsEnabled)
            preferenceToggle(l10n.settingsMomNotesToggle, keyPath: \.momNotesEnabled)
            preferenceToggle(l10n.settingsTummyTimeToggle, keyPath: \.showTummyTimeOnHome)

            captionedToggle(
                title: l10n.settingsLiveActivityToggle,
                caption: l10n.settingsLiveActivityCaption,
                keyPath: \.sleepLiveActivityEnabled
            )
            captionedToggle(
                title: l10n.settingsFeedLiveActivityToggle,
                caption: l10n.settingsFeedLiveActivityCaption,
                keyPath: \.feedLiveActivityEnabled
            )
            captionedToggle(
                title: l10n.settingsHomeWidgetToggle,
                caption: l10n.settingsHomeWidgetCaption,
                keyPath: \.homeWidgetEnabled
            )

            caregiverInputRow
            saveCaregiverRow
        } header: {
            Text(l10n.settingsComfortSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        }
        .onChange(of: resetRevision) { _, _ in
            caregiverNameDraft = ""
        }
    }

    private func preferenceToggle(
        _ title: String,
        keyPath: WritableKeyPath<UserPreferences, Bool>
    ) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { store.preferences[keyPath: keyPath] },
                set: { next in
                    Task { _ = await store.updatePreferences { $0[keyPath: keyPath] = next } }
                }
            )
        )
        .tint(palette.accent)
        .frame(minHeight: NotebookSpacing.minHitTarget)
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private func captionedToggle(
        title: String,
        caption: String,
        keyPath: WritableKeyPath<UserPreferences, Bool>
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Toggle(
                title,
                isOn: Binding(
                    get: { store.preferences[keyPath: keyPath] },
                    set: { next in
                        Task { _ = await store.updatePreferences { $0[keyPath: keyPath] = next } }
                    }
                )
            )
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)

            Text(caption)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, NotebookSpacing.xxs)
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private var caregiverInputRow: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            Text(l10n.settingsCaregiverLabel)
                .font(.caption)
                .foregroundStyle(palette.secondaryText)
            TextField(
                "",
                text: $caregiverNameDraft,
                prompt: Text(l10n.settingsCaregiverPlaceholder).foregroundStyle(palette.secondaryText)
            )
            .foregroundStyle(palette.primaryText)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .accessibilityLabel(l10n.settingsCaregiverLabel)
        }
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }

    private var saveCaregiverRow: some View {
        Button {
            Task {
                let trimmed = String(caregiverNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
                let saved = await store.updatePreferences { prefs in
                    prefs.optionalCaregiverName = trimmed.isEmpty ? nil : trimmed
                }
                if saved {
                    caregiverNameDraft = store.preferences.optionalCaregiverName ?? ""
                }
            }
        } label: {
            Text(l10n.saveAction)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .center)
        }
        .listRowBackground(palette.surface)
        .listRowSeparatorTint(palette.border)
    }
}
