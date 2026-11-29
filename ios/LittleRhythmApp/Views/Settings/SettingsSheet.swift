import LittleRhythmCore
import SwiftUI

/// Native iOS grouped Settings sheet ("Podešavanja") split into modular <= 300-line sections (`16.9`).
public struct SettingsSheet: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let onOpenBackupImport: (() -> Void)?
    let onOpenPostcard: (() -> Void)?
    let onOpenFeedback: (() -> Void)?

    @Environment(\.dismiss) private var dismiss

    @State private var resetRevision: Int = 0
    @State private var showEraseFirstAlert: Bool = false
    @State private var showEraseSecondAlert: Bool = false
    @State private var showPostcardFallback: Bool = false
    @State private var showBackupImportFallback: Bool = false
    @State private var showFeedbackFallback: Bool = false
    @State private var showCSVImportSheet: Bool = false
    @State private var showAnonymousSummarySheet: Bool = false

    public init(
        store: AppStore,
        palette: NurseryPalette,
        onOpenBackupImport: (() -> Void)? = nil,
        onOpenPostcard: (() -> Void)? = nil,
        onOpenFeedback: (() -> Void)? = nil
    ) {
        self.store = store
        self.palette = palette
        self.onOpenBackupImport = onOpenBackupImport
        self.onOpenPostcard = onOpenPostcard
        self.onOpenFeedback = onOpenFeedback
    }

    private var l10n: L10n { store.l10n }
    private var locale: AppLocale { store.preferences.preferredLocale }

    public var body: some View {
        NavigationStack {
            List {
                if let errorMessage = store.lastErrorMessage {
                    Section {
                        InlineErrorBanner(
                            message: errorMessage,
                            closeTitle: l10n.closeAction,
                            palette: palette
                        ) {
                            store.dismissError()
                        }
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                    }
                }

                SettingsSupportSection(
                    l10n: l10n,
                    palette: palette,
                    appStoreWriteReviewURL: store.appStoreWriteReviewURL,
                    onOpenFeedback: openFeedbackFlow
                )

                SettingsBabyProfileSection(store: store, palette: palette, resetRevision: resetRevision)
                SettingsAppearanceLanguageSection(store: store, palette: palette)
                SettingsComfortPrivacySection(store: store, palette: palette, resetRevision: resetRevision)

                SettingsNightHelpersSection(
                    locale: locale,
                    title: l10n.settingsNightHelpersTitle,
                    palette: palette,
                    store: store
                )

                SettingsDataBackupSection(
                    store: store,
                    palette: palette,
                    resetRevision: resetRevision,
                    onOpenPostcard: openPostcardFlow,
                    onOpenBackupImport: openBackupImportFlow,
                    onOpenCSVImport: { showCSVImportSheet = true }
                )

                SettingsDiagnosticsHelpSection(
                    store: store,
                    palette: palette,
                    resetRevision: resetRevision,
                    onOpenAnonymousSummary: { showAnonymousSummarySheet = true }
                )

                SettingsLegalLinksSection(l10n: l10n, palette: palette)

                eraseSection
            }
            .listStyle(.insetGrouped)
            .scrollContentBackground(.hidden)
            .background(palette.background)
            .navigationTitle(l10n.screenSettingsTitle)
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(l10n.closeAction) { dismiss() }
                        .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .alert(l10n.settingsEraseConfirmTitle, isPresented: $showEraseFirstAlert) {
                Button(l10n.cancelAction, role: .cancel) {}
                Button(l10n.settingsEraseContinueAction, role: .destructive) {
                    showEraseSecondAlert = true
                }
            } message: {
                Text(l10n.settingsEraseConfirmBody)
            }
            .alert(l10n.settingsEraseFinalTitle, isPresented: $showEraseSecondAlert) {
                Button(l10n.cancelAction, role: .cancel) {}
                Button(l10n.settingsEraseConfirmAction, role: .destructive) {
                    Task {
                        await store.eraseAllLocalData()
                        resetRevision += 1
                    }
                }
            } message: {
                Text(l10n.settingsEraseFinalBody)
            }
            .sheet(isPresented: $showPostcardFallback) {
                FamilyPostcardSheet(store: store, palette: palette)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showBackupImportFallback) {
                BackupImportSheet(store: store, palette: palette)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showFeedbackFallback) {
                FeedbackSheet(store: store, palette: palette)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showCSVImportSheet) {
                OnboardingCSVImportSheet(store: store, palette: palette) { _ in }
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .sheet(isPresented: $showAnonymousSummarySheet) {
                SettingsAnonymousSummarySheet(store: store, palette: palette)
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
                    .presentationBackground(palette.background)
                    .tint(palette.accent)
                    .hapticsEnabled(store.preferences.hapticsEnabled)
                    .motionClock(store.clock)
            }
            .onDisappear {
                DatabaseLocator.purgeTemporaryExportFiles()
            }
        }
        .preferredColorScheme(palette.colorScheme)
    }

    private var eraseSection: some View {
        Section {
            Button(role: .destructive) {
                showEraseFirstAlert = true
            } label: {
                Text(l10n.settingsEraseButton)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.warningAccent)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .center)
            }
            .accessibilityIdentifier("settings.eraseAll.button")
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)
        } header: {
            Text(l10n.settingsDangerSection)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.warningAccent)
                .textCase(nil)
        }
    }

    private func openFeedbackFlow() {
        if let onOpenFeedback {
            onOpenFeedback()
        } else {
            showFeedbackFallback = true
        }
    }

    private func openPostcardFlow() {
        if let onOpenPostcard {
            onOpenPostcard()
        } else {
            showPostcardFallback = true
        }
    }

    private func openBackupImportFlow() {
        if let onOpenBackupImport {
            onOpenBackupImport()
        } else {
            showBackupImportFallback = true
        }
    }
}
