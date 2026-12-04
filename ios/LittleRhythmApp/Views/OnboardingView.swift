import LittleRhythmCore
import SwiftUI

/// A welcome with optional profile fields, followed by Home and its one-time feed-pad hint.
public struct OnboardingView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    @State private var nicknameDraft = ""
    @State private var includeBirthDate = false
    @State private var birthDateDraft = Date()
    @State private var isFinishing = false
    @State private var feedingMode: FeedingMode?
    @State private var isImportPresented = false

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    public var body: some View {
        ScrollView {
            VStack(spacing: NotebookSpacing.md) {
                HStack {
                    Spacer()
                    languageMenu
                }
                if let errorMessage = store.lastErrorMessage {
                    InlineErrorBanner(
                        message: errorMessage, closeTitle: l10n.closeAction,
                        palette: palette, onDismiss: { store.dismissError() }
                    )
                }
                welcome
                OnboardingProfileFields(
                    nicknameDraft: $nicknameDraft, includeBirthDate: $includeBirthDate,
                    birthDateDraft: $birthDateDraft, maxDate: store.currentNow, timeZone: store.currentTimeZone,
                    l10n: l10n, palette: palette
                )
                feedingChoices
                if dynamicTypeSize.isAccessibilitySize { actions }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.sm)
        }
        .scrollDismissesKeyboard(.interactively)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !dynamicTypeSize.isAccessibilitySize {
                actions
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.vertical, NotebookSpacing.xs)
                    .background(palette.background)
            }
        }
        .ritamCanvasBackground(palette: palette)
        .onAppear { birthDateDraft = store.currentNow }
        .sheet(isPresented: $isImportPresented) {
            OnboardingCSVImportSheet(store: store, palette: palette) { _ in }
                .ritamSheetPresentation(palette: palette)
        }
    }

    private var welcome: some View {
        VStack(spacing: NotebookSpacing.xs) {
            MascotView(
                state: .wave, palette: palette, size: dynamicTypeSize.isAccessibilitySize ? 88 : 136,
                suppressContinuousMotion: true
            )
            Text(l10n.onboardingGiftHeadline)
                .titleRounded(.largeTitle, weight: .bold)
                .foregroundStyle(palette.primaryText)
                .background(palette.background)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("onboarding.headline")
            VStack(spacing: NotebookSpacing.xxs) {
                Text(l10n.onboardingGiftPrivacy)
                    .accessibilityIdentifier("onboarding.backupPrivacy")
                Text(l10n.onboardingGiftNoAccounts)
            }
            .font(.body.weight(.medium))
            .foregroundStyle(palette.primaryText)
            .frame(maxWidth: .infinity)
            .padding(.vertical, NotebookSpacing.xs)
            .background(palette.background)
        }
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity)
    }

    private var actions: some View {
        VStack(spacing: NotebookSpacing.xxs) {
            Button(l10n.onboardingStartAction) {
                Task { await finishOnboarding(saveProfile: true) }
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent, foregroundColor: palette.onAccentText, minHeight: 58
                )
            )
            .accessibilityIdentifier("onboarding.start")

            Button {
                Task { await finishOnboarding(saveProfile: false) }
            } label: {
                Text(l10n.onboardingSkipAction)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("onboarding.skip")

            Button {
                isImportPresented = true
            } label: {
                Text(l10n.onboardingImportHistory)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressableButtonStyle())
            .accessibilityIdentifier("onboarding.importHistory")
        }
        .disabled(isFinishing)
    }

    private var feedingChoices: some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
            : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.onboardingFeedingQuestion)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .accessibilityAddTraits(.isHeader)

            layout {
                ForEach(FeedingMode.allCases, id: \.self) { mode in
                    Button {
                        feedingMode = feedingMode == mode ? nil : mode
                    } label: {
                        Text(l10n.feedingFocusName(mode))
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(
                        NurseryChipButtonStyle(
                            palette: palette, isSelected: feedingMode == mode, accent: palette.accent
                        )
                    )
                    .accessibilityAddTraits(feedingMode == mode ? .isSelected : [])
                    .accessibilityIdentifier("onboarding.feeding.\(mode.rawValue)")
                }
            }
            Text(l10n.onboardingFeedingSettingsNote)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var languageMenu: some View {
        let chip = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Menu {
            Button("Srpski (latinica)") { Task { _ = await store.updatePreferences { $0.preferredLocale = .srLatn } } }
            Button("English") { Task { _ = await store.updatePreferences { $0.preferredLocale = .en } } }
        } label: {
            Label(store.preferences.preferredLocale == .srLatn ? "SR" : "EN", systemImage: "globe")
                .font(.subheadline.weight(.medium)).foregroundStyle(palette.primaryText)
                .padding(.horizontal, NotebookSpacing.sm)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(chip.fill(palette.surface))
                .overlay(chip.stroke(palette.border, lineWidth: 1))
        }
        .accessibilityLabel(l10n.settingsLanguageLabel)
        .accessibilityValue(store.preferences.preferredLocale == .srLatn ? "Srpski (latinica)" : "English")
        .accessibilityIdentifier("onboarding.language")
    }

    private func finishOnboarding(saveProfile: Bool) async {
        guard !isFinishing else { return }
        isFinishing = true
        defer { isFinishing = false }
        let trimmed = nicknameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if feedingMode != nil || (saveProfile && (!trimmed.isEmpty || includeBirthDate)) {
            var updated = store.babyProfile
            if let feedingMode { updated.feedingMode = feedingMode }
            if saveProfile && !trimmed.isEmpty { updated.nickname = String(trimmed.prefix(32)) }
            if saveProfile && includeBirthDate {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = store.currentTimeZone
                let parts = calendar.dateComponents([.year, .month, .day], from: birthDateDraft)
                updated.birthDateIso = String(
                    format: "%04d-%02d-%02d", parts.year ?? 2026, parts.month ?? 1, parts.day ?? 1
                )
                updated.manualStage = nil
            }
            guard await store.saveBabyProfile(updated, playHaptic: false) else { return }
        }
        await store.completeOnboarding()
    }
}
