import LittleRhythmCore
import SwiftUI

/// Calm 3-screen progressive onboarding with persistent mascot choreography,
/// welded primary CTA, directional page transitions, 3 a.m. fast escape, and keyboard-safe footer.
public struct OnboardingView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    let sharedMascotNamespace: Namespace.ID
    let onQuickLogFeed: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @FocusState private var isNameFocused: Bool

    @State private var step: OnboardingStep = .cover
    @State private var isMovingForward = true
    @State private var hasAppeared = false
    @State private var nicknameDraft = ""
    @State private var includeBirthDate = false
    @State private var birthDateDraft = Date()
    @State private var feedingMode: FeedingMode?
    @State private var isFinishing = false
    @State private var isImportPresented = false
    @State private var importedCSVConfirmation: String? = nil
    @State private var selectionHapticCount = 0
    @State private var finishHapticCount = 0
    @State private var mascotTiltCount = 0
    @State private var mascotNodCount = 0

    public init(
        store: AppStore,
        palette: NurseryPalette,
        mascotNamespace: Namespace.ID,
        onQuickLogFeed: @escaping () -> Void = {}
    ) {
        self.store = store
        self.palette = palette
        self.sharedMascotNamespace = mascotNamespace
        self.onQuickLogFeed = onQuickLogFeed
        let importedNickname = store.babyProfile.nickname?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        self._nicknameDraft = State(initialValue: importedNickname)
        if let iso = store.babyProfile.birthDateIso,
            let existingBirthDate = DevelopmentalStage.parseIsoCalendarDate(iso, in: store.currentTimeZone)
        {
            self._includeBirthDate = State(initialValue: true)
            self._birthDateDraft = State(initialValue: existingBirthDate)
        }
        if store.babyProfile.feedingMode != .breastfeeding {
            self._feedingMode = State(initialValue: store.babyProfile.feedingMode)
        }
    }

    private var l10n: L10n { store.l10n }

    private var mascotSize: CGFloat {
        if dynamicTypeSize.isAccessibilitySize {
            return step == .cover ? 96 : 72
        }
        switch step {
        case .cover: return 156
        case .profile: return isNameFocused ? 76 : 116
        case .feeding: return 104
        }
    }

    private var mascotState: MascotState {
        switch step {
        case .cover: return .wave
        case .profile: return .idle
        case .feeding: return .resting
        }
    }

    private var mascotTopSpacerHeight: CGFloat {
        if dynamicTypeSize.isAccessibilitySize { return NotebookSpacing.xs }
        switch step {
        case .cover: return 24
        case .profile: return isNameFocused ? 0 : 8
        case .feeding: return 4
        }
    }

    private var primaryActionTitle: String {
        switch step {
        case .cover: return l10n.onboardingStartGentlyAction
        case .profile: return l10n.onboardingContinueAction
        case .feeding: return l10n.onboardingOpenNotebookAction
        }
    }

    private var primaryActionID: String {
        switch step {
        case .cover: return "onboarding.start"
        case .profile: return "onboarding.continue"
        case .feeding: return "onboarding.finish"
        }
    }

    private var footerClearanceHeight: CGFloat {
        switch step {
        case .cover: return dynamicTypeSize.isAccessibilitySize ? 270 : 216
        case .profile, .feeding: return dynamicTypeSize.isAccessibilitySize ? 190 : 148
        }
    }

    public var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                topBar
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.top, NotebookSpacing.xs)
                    .padding(.bottom, NotebookSpacing.xs)

                ScrollView {
                    VStack(spacing: NotebookSpacing.lg) {
                        if let errorMessage = store.lastErrorMessage {
                            InlineErrorBanner(
                                message: errorMessage,
                                closeTitle: l10n.closeAction,
                                palette: palette,
                                onDismiss: { store.dismissError() }
                            )
                        }
                        if let importedCSVConfirmation {
                            InlineSuccessBanner(
                                message: importedCSVConfirmation,
                                actionTitle: l10n.closeAction,
                                palette: palette
                            ) { self.importedCSVConfirmation = nil }
                        }

                        Color.clear
                            .frame(height: mascotTopSpacerHeight)
                            .animation(
                                reduceMotion ? .none : .spring(duration: 0.48, bounce: 0.06),
                                value: mascotTopSpacerHeight
                            )

                        OnboardingMascotStage(
                            state: mascotState,
                            size: mascotSize,
                            palette: palette,
                            namespace: sharedMascotNamespace,
                            tiltTrigger: mascotTiltCount,
                            nodTrigger: mascotNodCount,
                            glowBoost: step == .feeding && feedingMode != nil
                        )
                        .opacity(hasAppeared ? 1 : 0)
                        .offset(y: hasAppeared || reduceMotion ? 0 : 12)
                        .animation(reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.55), value: hasAppeared)
                        .animation(reduceMotion ? .none : .spring(duration: 0.5, bounce: 0.08), value: mascotSize)

                        stepBody
                            .id(step)
                            .transition(directionalStepTransition)
                    }
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.bottom, footerClearanceHeight)
                }
                .scrollBounceBehavior(.basedOnSize)
                .scrollDismissesKeyboard(.interactively)
                .simultaneousGesture(
                    TapGesture().onEnded {
                        if isNameFocused { isNameFocused = false }
                    },
                    including: isNameFocused ? .gesture : .subviews
                )
            }

            VStack(spacing: 0) {
                Spacer(minLength: 0)
                weldedFooter
                    .padding(.horizontal, NotebookSpacing.screenInset)
                    .padding(.top, NotebookSpacing.sm)
                    .padding(.bottom, NotebookSpacing.md)
                    .background(footerGradientBacking)
            }
            .ignoresSafeArea(.keyboard, edges: .bottom)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isNameFocused {
                OnboardingKeyboardDoneBar(title: l10n.doneAction, palette: palette) {
                    selectionHapticCount += 1
                    isNameFocused = false
                }
                .transition(.opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.18) : .smooth(duration: 0.28), value: isNameFocused)
        .animation(
            reduceMotion ? .easeOut(duration: 0.15) : .snappy(duration: 0.24), value: store.preferences.preferredLocale
        )
        .ritamCanvasBackground(palette: palette)
        .haptic(.selection, trigger: selectionHapticCount)
        .haptic(.keepsakeBloom, trigger: finishHapticCount)
        .onAppear {
            if store.babyProfile.birthDateIso == nil && !includeBirthDate {
                birthDateDraft = store.currentNow
            }
            if !hasAppeared { hasAppeared = true }
        }
        .sheet(isPresented: $isImportPresented) {
            OnboardingCSVImportSheet(store: store, palette: palette) { importedCount in
                if importedCount > 0 {
                    let message = l10n.onboardingImportedCSVCount(importedCount)
                    importedCSVConfirmation = message
                    store.postAccessibilityAnnouncement(message, delayMilliseconds: 150)
                }
            }
            .ritamSheetPresentation(palette: palette)
        }
    }

    // MARK: - Top Bar & Step Body

    private var topBar: some View {
        ZStack {
            if step == .cover {
                HStack(spacing: NotebookSpacing.xs) {
                    OnboardingSkipPill(title: l10n.onboardingSkipShortAction, palette: palette) {
                        handleSkipAction()
                    }
                    Spacer(minLength: NotebookSpacing.xs)
                    OnboardingLanguagePill(
                        currentLocale: store.preferences.preferredLocale,
                        l10n: l10n,
                        palette: palette
                    ) {
                        selectionHapticCount += 1
                        mascotTiltCount += 1
                        let next: AppLocale = store.preferences.preferredLocale == .srLatn ? .en : .srLatn
                        Task { _ = await store.updatePreferences { $0.preferredLocale = next } }
                    }
                }
                .transition(.opacity)
            } else {
                OnboardingTopBar(
                    stepIndex: step == .profile ? 1 : 2,
                    totalSteps: 2,
                    l10n: l10n,
                    palette: palette
                ) {
                    isNameFocused = false
                    selectionHapticCount += 1
                    navigate(to: step == .feeding ? .profile : .cover)
                }
                .transition(.opacity.combined(with: .offset(x: -10)))
            }
        }
        .frame(minHeight: NotebookSpacing.minHitTarget)
        .animation(reduceMotion ? .easeOut(duration: 0.18) : .smooth(duration: 0.34), value: step == .cover)
    }

    @ViewBuilder
    private var stepBody: some View {
        switch step {
        case .cover:
            OnboardingCoverBody(l10n: l10n, palette: palette, hasAppeared: hasAppeared)
        case .profile:
            OnboardingProfileBody(
                nicknameDraft: $nicknameDraft, includeBirthDate: $includeBirthDate,
                birthDateDraft: $birthDateDraft, isNameFocused: $isNameFocused,
                maxDate: store.currentNow, timeZone: store.currentTimeZone,
                l10n: l10n, palette: palette
            ) {
                mascotNodCount += 1
            }
        case .feeding:
            OnboardingFeedingBody(feedingMode: $feedingMode, l10n: l10n, palette: palette) {
                mascotNodCount += 1
            }
        }
    }

    // MARK: - Welded Footer & Floating Done Pill

    private var weldedFooter: some View {
        VStack(spacing: NotebookSpacing.xs) {
            Button(action: handlePrimaryAction) {
                Text(primaryActionTitle)
                    .contentTransition(.opacity)
                    .id(primaryActionTitle)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent, foregroundColor: palette.onAccentText, minHeight: 58
                )
            )
            .accessibilityIdentifier(primaryActionID)

            if step == .cover {
                Button(l10n.onboardingQuickFeedAction) {
                    selectionHapticCount += 1
                    Task { await quickEscapeToFeed() }
                }
                .buttonStyle(NotebookSecondaryActionRowStyle(palette: palette, minHeight: 50))
                .accessibilityIdentifier("onboarding.quickFeed")
                .transition(.opacity.combined(with: .offset(y: 6)))

                quietFooterButton(l10n.onboardingImportCSVShort, id: "onboarding.importHistory") {
                    isImportPresented = true
                }
                .transition(.opacity)
            } else {
                quietFooterButton(l10n.onboardingSkipAction, id: "onboarding.skip") {
                    handleSkipAction()
                }
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.18) : .smooth(duration: 0.36), value: step)
        .disabled(isFinishing)
    }

    private func quietFooterButton(_ title: String, id: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
                .contentTransition(.opacity)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier(id)
    }

    private var footerGradientBacking: some View {
        LinearGradient(
            colors: [palette.background.opacity(0), palette.background.opacity(0.95), palette.background],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea(edges: .bottom)
    }

    private var directionalStepTransition: AnyTransition {
        if reduceMotion { return .opacity }
        let enterX: CGFloat = isMovingForward ? 24 : -24
        let exitX: CGFloat = isMovingForward ? -18 : 18
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(x: enterX)).combined(with: .scale(scale: 0.985)),
            removal: .opacity.combined(with: .offset(x: exitX))
        )
    }

    // MARK: - Actions & Navigation

    private func handlePrimaryAction() {
        switch step {
        case .cover:
            selectionHapticCount += 1
            navigate(to: .profile)
        case .profile:
            isNameFocused = false
            selectionHapticCount += 1
            navigate(to: .feeding)
        case .feeding:
            finishHapticCount += 1
            Task { await finishOnboarding() }
        }
    }

    private func handleSkipAction() {
        isNameFocused = false
        finishHapticCount += 1
        Task { await finishOnboarding() }
    }

    private func navigate(to next: OnboardingStep) {
        isMovingForward = next.rawValue >= step.rawValue
        withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(duration: 0.48, bounce: 0.06)) {
            step = next
        }
    }

    private func quickEscapeToFeed() async {
        guard !isFinishing else { return }
        isFinishing = true
        defer { isFinishing = false }
        await store.completeOnboarding()
        onQuickLogFeed()
    }

    private func finishOnboarding() async {
        guard !isFinishing else { return }
        isFinishing = true
        defer { isFinishing = false }
        let trimmed = nicknameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        let shouldSaveFeeding = feedingMode != nil
        let shouldSaveIdentity = !trimmed.isEmpty || includeBirthDate
        if shouldSaveFeeding || shouldSaveIdentity {
            var updated = store.babyProfile
            if let feedingMode { updated.feedingMode = feedingMode }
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
            guard await store.saveBabyProfile(updated, playHaptic: false) else { return }
        }
        await store.completeOnboarding()
    }
}
