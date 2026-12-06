import LittleRhythmCore
import SwiftUI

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

    private var l10n: L10n { store.l10n }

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
        }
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
                if ok { caregiverNameDraft = store.preferences.optionalCaregiverName ?? "" }
            }
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
    }
}

struct SettingsDiagnosticsSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    @Binding var diagnosticBundleText: String?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var isPreparingDiagnostics = false
    @State private var copiedDiagnostics = false

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.settingsDiagnosticsSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                Button {
                    guard !isPreparingDiagnostics else { return }
                    isPreparingDiagnostics = true
                    Task {
                        diagnosticBundleText = await store.prepareZeroPIIDiagnosticBundle()
                        isPreparingDiagnostics = false
                    }
                } label: {
                    HStack(spacing: NotebookSpacing.xs) {
                        if isPreparingDiagnostics { ProgressView().tint(palette.accent) }
                        Text(l10n.settingsPrepareDiagnosticsButton)
                    }
                    .frame(maxWidth: .infinity, alignment: .center)
                }
                .disabled(isPreparingDiagnostics)
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette, minHeight: NotebookSpacing.actionRowMinHeight, foregroundColor: palette.accent
                    )
                )

                if let bundle = diagnosticBundleText {
                    ScrollView {
                        Text(bundle)
                            .calmCaption(design: .monospaced)
                            .foregroundStyle(palette.secondaryText)
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .frame(maxHeight: 260)
                    .padding(NotebookSpacing.sm)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )

                    let actionsLayout =
                        dynamicTypeSize.isAccessibilitySize
                        ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
                        : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
                    actionsLayout {
                        copyDiagnosticsButton(bundle)
                        ShareLink(item: bundle) {
                            Text(l10n.settingsShareDiagnosticsAction).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: true, accent: palette.accent))
                    }
                }

                Text(l10n.healthDisclaimer)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
                    .padding(NotebookSpacing.sm)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
                            .fill(palette.elevatedSurface)
                    )
                    .fixedSize(horizontal: false, vertical: true)

                externalResourceRow(urlString: "https://www.halobeba.rs/", title: l10n.settingsHaloBebaTitle)
                externalResourceRow(urlString: "https://www.aap.org/", title: "American Academy of Pediatrics (AAP)")
            }
            .nurseryCard(palette: palette)
        }
    }

    @ViewBuilder
    private func externalResourceRow(urlString: String, title: String) -> some View {
        if let url = URL(string: urlString) {
            NightSafeLink(url: url, title: title, palette: palette, l10n: l10n) {
                HStack {
                    Text(title).font(.subheadline.weight(.medium)).foregroundStyle(palette.accent)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.footnote.weight(.regular))
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)
                }
                .frame(minHeight: NotebookSpacing.minHitTarget)
            }
        }
    }

    private func copyDiagnosticsButton(_ bundle: String) -> some View {
        Button {
            #if canImport(UIKit)
            UIPasteboard.general.string = bundle
            #endif
            copiedDiagnostics = true
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                copiedDiagnostics = false
            }
        } label: {
            Text(copiedDiagnostics ? l10n.settingsCopiedAction : l10n.settingsCopyAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: false, accent: palette.accent))
    }
}
