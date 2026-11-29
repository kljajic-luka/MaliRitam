import LittleRhythmCore
import SwiftUI

/// Native grouped Appearance and Language sections inside Settings.
struct SettingsAppearanceLanguageSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    private var l10n: L10n { store.l10n }

    var body: some View {
        Section {
            Picker(
                l10n.settingsThemeLabel,
                selection: Binding(
                    get: { store.preferences.themePreference },
                    set: { next in
                        Task { _ = await store.updatePreferences { $0.themePreference = next } }
                    }
                )
            ) {
                Text(l10n.settingsThemeSystem).tag(ThemePreference.system)
                Text(l10n.themeDayName).tag(ThemePreference.day)
                Text(l10n.themeNightName).tag(ThemePreference.night)
            }
            .tint(palette.accent)
            .haptic(.selection, trigger: store.preferences.themePreference)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            Toggle(
                l10n.settingsAutoNightHours,
                isOn: Binding(
                    get: { store.preferences.autoNightHoursEnabled },
                    set: { next in
                        Task { _ = await store.updatePreferences { $0.autoNightHoursEnabled = next } }
                    }
                )
            )
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)
        } header: {
            Text(l10n.settingsAppearanceSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        }

        Section {
            Picker(
                l10n.settingsLanguageLabel,
                selection: Binding(
                    get: { store.preferences.preferredLocale },
                    set: { next in
                        Task { _ = await store.updatePreferences { $0.preferredLocale = next } }
                    }
                )
            ) {
                Text("Srpski (latinica)").tag(AppLocale.srLatn)
                Text("English").tag(AppLocale.en)
            }
            .tint(palette.accent)
            .haptic(.selection, trigger: store.preferences.preferredLocale)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)
        } header: {
            Text(l10n.settingsLanguageSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        }
    }
}
