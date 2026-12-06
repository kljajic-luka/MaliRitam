import LittleRhythmCore
import SwiftUI

#if canImport(ActivityKit) && os(iOS)
import ActivityKit
#endif
#if canImport(UIKit)
import UIKit
#endif

/// Extracted non-generic Settings subviews to keep `SettingsSheet.body`'s SwiftUI generic type depth
/// shallow (prevents `TypeDecoder::decodeMangledType` stack overflow on real iPhone hardware).
struct SettingsAppearanceSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsAppearanceSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                    Text(l10n.settingsThemeLabel)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)

                    if dynamicTypeSize.isAccessibilitySize {
                        VStack(spacing: NotebookSpacing.xs) {
                            themeChip(.system, title: l10n.settingsThemeSystem)
                            themeChip(.day, title: l10n.themeDayName)
                            themeChip(.night, title: l10n.themeNightName)
                        }
                    } else {
                        HStack(spacing: NotebookSpacing.xs) {
                            themeChip(.system, title: l10n.settingsThemeSystem)
                            themeChip(.day, title: l10n.themeDayName)
                            themeChip(.night, title: l10n.themeNightName)
                        }
                    }
                }
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Toggle(
                        l10n.settingsAutoNightHours,
                        isOn: Binding(
                            get: { store.preferences.autoNightHoursEnabled },
                            set: { next in
                                Task {
                                    _ = await store.updatePreferences { $0.autoNightHoursEnabled = next }
                                }
                            }
                        )
                    )
                    .tint(palette.accent)
                    .frame(minHeight: NotebookSpacing.minHitTarget)

                    Text(l10n.settingsAutoNightHoursCaption)
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(NotebookSpacing.md)
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    private func themeChip(_ preference: ThemePreference, title: String) -> some View {
        Button {
            Task {
                _ = await store.updatePreferences {
                    $0.themePreference = preference
                    $0.quickThemeOverride = nil
                }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: store.preferences.themePreference == preference,
                accent: palette.accent
            )
        )
    }
}

struct SettingsLanguageSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsLanguageSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: NotebookSpacing.xs) {
                        localeChip(.srLatn, title: "Srpski (latinica)")
                        localeChip(.en, title: "English")
                    }
                } else {
                    HStack(spacing: NotebookSpacing.xs) {
                        localeChip(.srLatn, title: "Srpski (latinica)")
                        localeChip(.en, title: "English")
                    }
                }
            }
            .nurseryCard(palette: palette)
        }
    }

    private func localeChip(_ localeValue: AppLocale, title: String) -> some View {
        Button {
            Task {
                _ = await store.updatePreferences { $0.preferredLocale = localeValue }
            }
        } label: {
            Text(title)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: store.preferences.preferredLocale == localeValue,
                accent: palette.accent
            )
        )
    }
}

struct SettingsComfortSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    @Binding var caregiverNameDraft: String

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var areLiveActivitiesEnabled = true
    @State private var showCaregiverSavedBadge = false
    @State private var caregiverBadgeTask: Task<Void, Never>?

    private var l10n: L10n { store.l10n }

    private var showsLiveActivityDisabledHelper: Bool {
        (store.preferences.sleepLiveActivityEnabled || store.preferences.feedLiveActivityEnabled)
            && !areLiveActivitiesEnabled
    }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsComfortSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(spacing: 0) {
                toggleRow(l10n.settingsHapticsToggle, get: { $0.hapticsEnabled }) { $0.hapticsEnabled = $1 }
                NotebookHairlineDivider(palette: palette)
                toggleRow(l10n.settingsShowTummyTimeToggle, get: { $0.showTummyTimeOnHome }) {
                    $0.showTummyTimeOnHome = $1
                }
                NotebookHairlineDivider(palette: palette)
                captionedToggleRow(
                    l10n.settingsLiveActivityToggle,
                    caption: l10n.settingsLiveActivityCaption,
                    get: { $0.sleepLiveActivityEnabled }
                ) { $0.sleepLiveActivityEnabled = $1 }
                NotebookHairlineDivider(palette: palette)
                captionedToggleRow(
                    l10n.settingsFeedLiveActivityToggle,
                    caption: l10n.settingsFeedLiveActivityCaption,
                    get: { $0.feedLiveActivityEnabled }
                ) { $0.feedLiveActivityEnabled = $1 }
                if showsLiveActivityDisabledHelper {
                    NotebookHairlineDivider(palette: palette)
                    liveActivityDisabledHelperRow
                }
                NotebookHairlineDivider(palette: palette)
                captionedToggleRow(
                    l10n.settingsHomeWidgetToggle,
                    caption: l10n.settingsHomeWidgetCaption,
                    get: { $0.homeWidgetEnabled }
                ) { $0.homeWidgetEnabled = $1 }
                NotebookHairlineDivider(palette: palette)
                caregiverInputRow
            }
            .notebookLedgerSurface(palette: palette)
            .onAppear { refreshLiveActivityStatus() }
            .onDisappear { caregiverBadgeTask?.cancel() }
            .onChange(of: scenePhase) { _, nextPhase in
                if nextPhase == .active { refreshLiveActivityStatus() }
            }
            .onChange(of: store.preferences.sleepLiveActivityEnabled) { _, _ in refreshLiveActivityStatus() }
            .onChange(of: store.preferences.feedLiveActivityEnabled) { _, _ in refreshLiveActivityStatus() }
        }
    }

    private func refreshLiveActivityStatus() {
        #if canImport(ActivityKit) && os(iOS)
        areLiveActivitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
        #else
        areLiveActivitiesEnabled = true
        #endif
    }

    private var liveActivityDisabledHelperRow: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsLiveActivityDisabledHelper)
                .calmCaption()
                .foregroundStyle(palette.warningAccent)
                .fixedSize(horizontal: false, vertical: true)

            #if canImport(UIKit)
            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Text(l10n.openDeviceSettingsAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                    .padding(.horizontal, NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .stroke(palette.border, lineWidth: 1)
                    )
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("settings.liveActivity.openSettings")
            #endif
        }
        .padding(NotebookSpacing.md)
    }

    private func toggleRow(
        _ title: String,
        get: @escaping (UserPreferences) -> Bool,
        set: @escaping (inout UserPreferences, Bool) -> Void
    ) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { get(store.preferences) },
                set: { next in Task { _ = await store.updatePreferences { set(&$0, next) } } }
            )
        )
        .tint(palette.accent)
        .frame(minHeight: NotebookSpacing.minHitTarget)
        .padding(NotebookSpacing.md)
    }

    private func captionedToggleRow(
        _ title: String,
        caption: String,
        get: @escaping (UserPreferences) -> Bool,
        set: @escaping (inout UserPreferences, Bool) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Toggle(
                title,
                isOn: Binding(
                    get: { get(store.preferences) },
                    set: { next in Task { _ = await store.updatePreferences { set(&$0, next) } } }
                )
            )
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)

            Text(caption)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.md)
    }

    private var caregiverInputRow: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsCaregiverLabelTitle)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)

            if showCaregiverSavedBadge {
                Label(l10n.undoCreatedBannerText, systemImage: "checkmark.circle.fill")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(palette.accent)
                    .transition(.opacity)
            }

            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    notebookTextField(
                        l10n.settingsCaregiverPlaceholder, text: $caregiverNameDraft, palette: palette,
                        axis: .horizontal)
                    saveCaregiverButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    notebookTextField(
                        l10n.settingsCaregiverPlaceholder, text: $caregiverNameDraft, palette: palette,
                        axis: .horizontal)
                    saveCaregiverButton
                }
            }
        }
        .padding(NotebookSpacing.md)
    }

    private var saveCaregiverButton: some View {
        Button(l10n.saveAction) {
            dismissActiveKeyboard()
            Task {
                let trimmed = String(caregiverNameDraft.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
                let ok = await store.updatePreferences { prefs in
                    prefs.optionalCaregiverName = trimmed.isEmpty ? nil : trimmed
                }
                if ok {
                    caregiverNameDraft = store.preferences.optionalCaregiverName ?? ""
                    caregiverBadgeTask?.cancel()
                    showCaregiverSavedBadge = true
                    store.postAccessibilityAnnouncement(l10n.undoCreatedBannerText, delayMilliseconds: 150)
                    caregiverBadgeTask = Task { @MainActor in
                        try? await Task.sleep(for: .seconds(2))
                        guard !Task.isCancelled else { return }
                        showCaregiverSavedBadge = false
                    }
                }
            }
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
    }
}
