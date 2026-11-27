import LittleRhythmCore
import SwiftUI

/// Calm 3-step Ellie-style onboarding (ADR-024):
/// 1) Why Mali Ritam exists (`wave` mascot), 2) Local-only privacy promise (`privacy` mascot),
/// 3) Optional nickname & birth date (`idle` mascot) with clear Skip -> Početna.
public struct OnboardingView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var step: OnboardingStep = .welcome
    @State private var isAdvancingForward = true
    @State private var nicknameDraft = ""
    @State private var includeBirthDate = false
    @State private var birthDateDraft = Date()
    @State private var isFinishing = false
    @State private var isCSVImportSheetPresented = false
    @State private var importedCSVCount = 0

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }
    private var resolvedTabMotion: ResolvedMotion {
        MotionResolver.resolve(.tab, reduceMotion: reduceMotion, clock: clock)
    }

    private var stepTransition: AnyTransition {
        guard !reduceMotion else { return .opacity }
        let offset = resolvedTabMotion.contentOffsetPoints
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(x: isAdvancingForward ? offset : -offset)),
            removal: .opacity.combined(with: .offset(x: isAdvancingForward ? -offset : offset))
        )
    }

    public var body: some View {
        VStack(spacing: 0) {
            topBar.padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.top, NotebookSpacing.sm).padding(.bottom, NotebookSpacing.xs)
            if let errorMessage = store.lastErrorMessage {
                InlineErrorBanner(
                    message: errorMessage, closeTitle: l10n.closeAction,
                    palette: palette, onDismiss: { store.dismissError() }
                )
                .padding(.horizontal, NotebookSpacing.screenInset).padding(.bottom, NotebookSpacing.xs)
            }
            ScrollView {
                stepContent.id(step).transition(stepTransition)
                    .padding(.horizontal, NotebookSpacing.screenInset).padding(.vertical, NotebookSpacing.md)
            }
            .animation(resolvedTabMotion.animation, value: step)
            bottomActions.padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.top, NotebookSpacing.sm).padding(.bottom, NotebookSpacing.lg)
        }
        .background(palette.background.ignoresSafeArea())
        .haptic(.selection, trigger: step)
        .onAppear { birthDateDraft = store.currentNow }
        .sheet(isPresented: $isCSVImportSheetPresented) {
            OnboardingCSVImportSheet(store: store, palette: palette) { insertedCount in
                importedCSVCount += insertedCount
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        switch step {
        case .welcome:
            OnboardingWelcomeStep(
                l10n: l10n,
                palette: palette,
                now: store.currentNow,
                timeZone: store.currentTimeZone
            )
        case .privacy: OnboardingPrivacyStep(l10n: l10n, palette: palette)
        case .profile:
            OnboardingProfileStep(
                nicknameDraft: $nicknameDraft, includeBirthDate: $includeBirthDate,
                birthDateDraft: $birthDateDraft, maxDate: store.currentNow,
                importedCSVCount: importedCSVCount, l10n: l10n, palette: palette,
                onImportCSVTap: { isCSVImportSheetPresented = true }
            )
        }
    }

    @ViewBuilder
    private var topBar: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack {
                    if step != .welcome { backButton }
                    Spacer(minLength: NotebookSpacing.xs)
                    languageMenu
                }
                stepIndicator
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                if step != .welcome {
                    backButton
                } else {
                    Color.clear.frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                }
                Spacer(minLength: NotebookSpacing.xs)
                stepIndicator
                Spacer(minLength: NotebookSpacing.xs)
                languageMenu
            }
        }
    }

    private var backButton: some View {
        Button {
            guard let previous = step.previous else { return }
            isAdvancingForward = false
            step = previous
        } label: {
            Image(systemName: "chevron.backward").font(.body.weight(.semibold)).foregroundStyle(palette.primaryText)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityLabel(l10n.onboardingBackAction).accessibilityIdentifier("onboarding.back")
    }

    private var stepIndicator: some View {
        HStack(spacing: NotebookSpacing.xs) {
            ForEach(OnboardingStep.allCases, id: \.self) { item in
                Capsule().fill(item == step ? palette.accent : palette.border)
                    .frame(width: item == step ? 20 : 6, height: 6)
            }
        }
        .motion(.select, value: step).accessibilityHidden(true)
    }

    private var bottomActions: some View {
        VStack(spacing: NotebookSpacing.xs) {
            if let nextStep = step.next {
                primaryButton(title: l10n.onboardingContinueAction, id: "onboarding.next") {
                    isAdvancingForward = true
                    step = nextStep
                }
            } else {
                primaryButton(title: l10n.onboardingStartAction, id: "onboarding.start") {
                    Task { await finishOnboarding(saveProfile: true) }
                }
                .disabled(isFinishing)
                Button {
                    Task { await finishOnboarding(saveProfile: false) }
                } label: {
                    Text(l10n.onboardingSkipAction).font(.subheadline.weight(.semibold))
                        .foregroundStyle(palette.secondaryText)
                        .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                        .contentShape(Rectangle())
                }
                .buttonStyle(PressableButtonStyle()).disabled(isFinishing).accessibilityIdentifier("onboarding.skip")
            }
        }
    }

    private func primaryButton(title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) { Text(title) }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent, foregroundColor: palette.onAccentText,
                    minHeight: NotebookSpacing.actionRowMinHeight
                )
            )
            .accessibilityIdentifier(id)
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
    }

    private func finishOnboarding(saveProfile: Bool) async {
        guard !isFinishing else { return }
        isFinishing = true
        defer { isFinishing = false }
        let trimmed = nicknameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if saveProfile && (!trimmed.isEmpty || includeBirthDate) {
            var updated = store.babyProfile
            if !trimmed.isEmpty { updated.nickname = String(trimmed.prefix(32)) }
            if includeBirthDate {
                var calendar = Calendar(identifier: .gregorian)
                calendar.timeZone = store.currentTimeZone
                let parts = calendar.dateComponents([.year, .month, .day], from: birthDateDraft)
                updated.birthDateIso = String(
                    format: "%04d-%02d-%02d", parts.year ?? 2026, parts.month ?? 1, parts.day ?? 1
                )
                updated.manualStage = nil
            }
            guard await store.saveBabyProfile(updated) else { return }
        }
        await store.completeOnboarding()
    }
}
