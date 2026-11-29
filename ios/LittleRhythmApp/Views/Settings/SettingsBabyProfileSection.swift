import LittleRhythmCore
import SwiftUI

/// Native grouped Baby Profile section inside Settings ("Profil bebe (opciono)").
struct SettingsBabyProfileSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let resetRevision: Int

    @State private var nicknameDraft: String
    @State private var hasBirthDate: Bool
    @State private var birthDateDraft: Date
    @State private var manualStageDraft: DevelopmentalStage?
    @State private var feedingModeDraft: FeedingMode
    @State private var volumeUnitDraft: VolumeUnit
    @State private var profileSavedFeedback: Bool = false
    @State private var savedResetTask: Task<Void, Never>?

    init(store: AppStore, palette: NurseryPalette, resetRevision: Int) {
        self.store = store
        self.palette = palette
        self.resetRevision = resetRevision

        let profile = store.babyProfile
        self._nicknameDraft = State(
            initialValue: profile.nickname ?? store.preferences.optionalBabyNickname ?? ""
        )
        if let iso = profile.birthDateIso,
            let parsed = DevelopmentalStage.parseIsoCalendarDate(iso, in: store.currentTimeZone)
        {
            self._hasBirthDate = State(initialValue: true)
            self._birthDateDraft = State(initialValue: parsed)
        } else {
            self._hasBirthDate = State(initialValue: false)
            self._birthDateDraft = State(initialValue: store.currentNow)
        }
        self._manualStageDraft = State(initialValue: profile.manualStage)
        self._feedingModeDraft = State(initialValue: profile.feedingMode)
        self._volumeUnitDraft = State(initialValue: profile.volumeUnit)
    }

    private var l10n: L10n { store.l10n }

    var body: some View {
        Section {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(l10n.settingsNicknameLabel)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
                TextField(
                    "",
                    text: $nicknameDraft,
                    prompt: Text(l10n.settingsNicknamePlaceholder).foregroundStyle(palette.secondaryText)
                )
                .foregroundStyle(palette.primaryText)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .accessibilityLabel(l10n.settingsNicknameLabel)
            }
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            Toggle(l10n.settingsBirthDateToggle, isOn: $hasBirthDate)
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .listRowBackground(palette.surface)
                .listRowSeparatorTint(palette.border)

            if hasBirthDate {
                DatePicker(
                    l10n.settingsBirthDateLabel,
                    selection: $birthDateDraft,
                    in: ...store.currentNow,
                    displayedComponents: [.date]
                )
                .tint(palette.accent)
                .monospacedDigit()
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .listRowBackground(palette.surface)
                .listRowSeparatorTint(palette.border)
            } else {
                Picker(l10n.settingsStagePickerLabel, selection: $manualStageDraft) {
                    Text(l10n.settingsStageNotSet).tag(DevelopmentalStage?.none)
                    Text(l10n.settingsStageMonth1).tag(DevelopmentalStage?.some(.month1))
                    Text(l10n.settingsStageMonths3To4).tag(DevelopmentalStage?.some(.circadianBridge))
                    Text(l10n.settingsStageMonths8To12).tag(DevelopmentalStage?.some(.steadyRhythm))
                }
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .listRowBackground(palette.surface)
                .listRowSeparatorTint(palette.border)
            }

            Picker(l10n.settingsFeedingFocusLabel, selection: $feedingModeDraft) {
                Text(l10n.settingsFeedingBreastfeeding).tag(FeedingMode.breastfeeding)
                Text(l10n.settingsFeedingFormula).tag(FeedingMode.formula)
                Text(l10n.settingsFeedingCombo).tag(FeedingMode.combo)
            }
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.settingsVolumeUnitLabel)
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                Picker(l10n.settingsVolumeUnitLabel, selection: $volumeUnitDraft) {
                    Text("ml").tag(VolumeUnit.ml)
                    Text("oz").tag(VolumeUnit.oz)
                }
                .pickerStyle(.segmented)
                .haptic(.selection, trigger: volumeUnitDraft)
            }
            .padding(.vertical, NotebookSpacing.xxs)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)

            Button {
                Task { await saveProfileDraft() }
            } label: {
                Text(profileSavedFeedback ? l10n.settingsProfileSavedFeedback : l10n.settingsProfileSaveAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.accent)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .center)
            }
            .disabled(store.isSubmitting)
            .listRowBackground(palette.surface)
            .listRowSeparatorTint(palette.border)
        } header: {
            Text(l10n.settingsProfileSectionTitle)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .textCase(nil)
        } footer: {
            if !hasBirthDate {
                Text(l10n.settingsStagePickerFooter)
                    .font(.caption)
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .onChange(of: store.babyProfile) { _, updated in
            syncDrafts(from: updated)
        }
        .onChange(of: resetRevision) { _, _ in
            nicknameDraft = ""
            hasBirthDate = false
            manualStageDraft = nil
        }
        .onDisappear {
            savedResetTask?.cancel()
            savedResetTask = nil
        }
    }

    private func syncDrafts(from updated: BabyProfile) {
        nicknameDraft = updated.nickname ?? ""
        if let iso = updated.birthDateIso,
            let parsed = DevelopmentalStage.parseIsoCalendarDate(iso, in: store.currentTimeZone)
        {
            hasBirthDate = true
            birthDateDraft = parsed
        } else {
            hasBirthDate = false
        }
        manualStageDraft = updated.manualStage
        feedingModeDraft = updated.feedingMode
        volumeUnitDraft = updated.volumeUnit
    }

    private func saveProfileDraft() async {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = store.currentTimeZone
        let isoBirthDate: String?
        if hasBirthDate {
            let comps = calendar.dateComponents([.year, .month, .day], from: birthDateDraft)
            isoBirthDate = String(
                format: "%04d-%02d-%02d",
                comps.year ?? 2026,
                comps.month ?? 1,
                comps.day ?? 1
            )
        } else {
            isoBirthDate = nil
        }

        var updated = store.babyProfile
        updated.nickname = nicknameDraft
        updated.birthDateIso = isoBirthDate
        updated.manualStage = hasBirthDate ? nil : manualStageDraft
        updated.feedingMode = feedingModeDraft
        updated.volumeUnit = volumeUnitDraft

        let saved = await store.saveBabyProfile(updated)
        if saved {
            nicknameDraft = store.babyProfile.nickname ?? ""
            profileSavedFeedback = true
            savedResetTask?.cancel()
            savedResetTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                profileSavedFeedback = false
            }
        }
    }
}
