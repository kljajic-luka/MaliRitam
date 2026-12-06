import LittleRhythmCore
import SwiftUI

/// Full `Podešavanja → Zajedno` screen: invite flow, display name, connected phones, and stop sharing.
public struct ZajednoDetailView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var isNameFieldFocused: Bool
    @State private var displayNameDraft: String = ""
    @State private var hasEditedName: Bool = false
    @State private var nameSavedFeedback: Bool = false
    @State private var showStopConfirm: Bool = false
    @State private var saveNameTask: Task<Void, Never>?
    @State private var nameFeedbackTask: Task<Void, Never>?
    @State private var statusBannerMessage: String? = nil
    @State private var statusBannerTask: Task<Void, Never>?

    public init(store: AppStore, palette: NurseryPalette) {
        self.store = store
        self.palette = palette
    }

    private var l10n: L10n { store.l10n }

    public var body: some View {
        @Bindable var zajedno = store.zajedno
        ScrollView {
            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                if let errorMessage = zajedno.errorMessage {
                    InlineErrorBanner(
                        message: errorMessage,
                        closeTitle: l10n.closeAction,
                        palette: palette
                    ) {
                        zajedno.errorMessage = nil
                    }
                }
                if let statusBannerMessage {
                    InlineSuccessBanner(
                        message: statusBannerMessage,
                        actionTitle: l10n.closeAction,
                        palette: palette
                    ) { self.statusBannerMessage = nil }
                }

                switch zajedno.state {
                case .off:
                    offSection
                case .unavailable(let reason):
                    ZajednoUnavailableSection(
                        reason: reason,
                        isWorking: store.zajedno.isWorking,
                        l10n: l10n,
                        palette: palette
                    ) {
                        Task { await store.retryZajednoAvailability() }
                    }
                case .waitingForPartner:
                    waitingSection
                case .sharing(let summary):
                    sharingSection(summary: summary)
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(palette.background)
        .navigationTitle(l10n.zajednoTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear { syncDraftFromStore(force: true) }
        .onChange(of: zajedno.state) { oldState, newState in
            syncDraftFromStore(force: false)
            switch (oldState, newState) {
            case (.sharing, .off), (.waitingForPartner, .off):
                showStatusBanner(l10n.zajednoStopSharingBanner)
            case (.off, .sharing), (.waitingForPartner, .sharing):
                showStatusBanner(l10n.zajednoConnectedBanner)
            default:
                break
            }
        }
        .onChange(of: displayNameDraft) { _, _ in
            if isNameFieldFocused {
                hasEditedName = true
            }
        }
        .onDisappear {
            saveNameTask?.cancel()
            nameFeedbackTask?.cancel()
            statusBannerTask?.cancel()
        }
        .sheet(isPresented: $zajedno.isShareSheetPresented) {
            ZajednoShareSheetView(store: store, palette: palette)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .ritamSheetPresentation(palette: palette)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
        }
        .sheet(
            item: $zajedno.activeCloudShareSession,
            onDismiss: { Task { await store.refreshZajedno() } },
            content: { session in
                ZajednoCloudSharingView(
                    session: session,
                    colorScheme: palette.colorScheme,
                    shareTitle: "\(l10n.appName) · \(l10n.zajednoTitle)",
                    onDidSaveShare: { Task { await store.refreshZajedno() } },
                    onDidStopSharing: {
                        Task {
                            store.zajedno.activeCloudShareSession = nil
                            await store.stopZajednoSharing()
                        }
                    },
                    onFailedToSave: {
                        store.zajedno.errorMessage = l10n.zajednoActionError
                    }
                )
                .preferredColorScheme(palette.colorScheme)
                .tint(palette.accent)
            }
        )
        .alert(l10n.zajednoStopSharingConfirmTitle, isPresented: $showStopConfirm) {
            Button(l10n.cancelAction, role: .cancel) {}
            Button(l10n.zajednoStopSharingAction, role: .destructive) {
                Task { await store.stopZajednoSharing() }
            }
            .accessibilityIdentifier("zajedno.stopSharing.confirm")
        } message: {
            Text(l10n.zajednoStopSharingKeepCopyNote)
        }
    }
}

private extension ZajednoDetailView {
    private var offSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                if dynamicTypeSize < .accessibility3 {
                    MascotView(
                        state: palette.resolvedTheme == .night ? .sleeping : .idle,
                        palette: palette,
                        size: 76
                    )
                    .accessibilityHidden(true)
                }

                Text(l10n.zajednoInviteSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)

            displayNameCard(showsSaveButton: false)

            Button {
                isNameFieldFocused = false
                Task { await store.enableZajednoAndOpenInvite(displayName: displayNameDraft) }
            } label: {
                inviteActionLabel(l10n.zajednoInviteAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText
                )
            )
            .disabled(store.zajedno.isWorking)
            .accessibilityLabel(l10n.zajednoInviteAction)
            .accessibilityIdentifier("zajedno.invite.button")

            if let privacyURL = LittleRhythmPublicLinks.privacyPolicyURL {
                NightSafeLink(
                    url: privacyURL,
                    title: l10n.settingsPrivacyPolicyLink,
                    detail: l10n.zajednoCloudKitPrivacyFootnote,
                    palette: palette,
                    l10n: l10n
                ) {
                    HStack(spacing: NotebookSpacing.xs) {
                        Text("\(l10n.zajednoCloudKitPrivacyFootnote) \(l10n.settingsPrivacyPolicyLink)")
                            .calmCaption()
                            .foregroundStyle(palette.secondaryText)
                            .multilineTextAlignment(.leading)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: NotebookSpacing.xs)
                        Image(systemName: "arrow.up.right")
                            .font(.footnote.weight(.regular))
                            .foregroundStyle(palette.accent)
                            .accessibilityHidden(true)
                    }
                    .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                    .padding(.horizontal, NotebookSpacing.xs)
                    .contentShape(Rectangle())
                }
                .accessibilityIdentifier("zajedno.privacyLink")
            }
        }
    }

    private var waitingSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                HStack(spacing: NotebookSpacing.sm) {
                    MascotView(
                        state: palette.resolvedTheme == .night ? .sleeping : .resting,
                        palette: palette,
                        size: 56
                    )
                    .accessibilityHidden(true)
                    Text(l10n.zajednoWaitingTitle)
                        .titleRounded(.headline)
                        .foregroundStyle(palette.primaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                }

                Text(l10n.zajednoWaitingBody)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)

            displayNameCard(showsSaveButton: true)

            Button {
                Task { await store.openZajednoInviteSheet() }
            } label: {
                inviteActionLabel(l10n.zajednoResendInviteAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText
                )
            )
            .disabled(store.zajedno.isWorking)
            .accessibilityLabel(l10n.zajednoResendInviteAction)
            .accessibilityIdentifier("zajedno.resendInvite.button")

            stopSharingBlock
        }
    }

    private func inviteActionLabel(_ title: String) -> some View {
        Text(store.zajedno.isWorking ? l10n.zajednoPreparingInviteLabel : title)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .center)
    }

    private func sharingSection(summary: ZajednoShareSummary) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            ZajednoParticipantsCard(
                summary: summary,
                timeZone: store.currentTimeZone,
                l10n: l10n,
                palette: palette
            )
            displayNameCard(showsSaveButton: true)

            Text(l10n.zajednoPrivacyReminder)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.xs)

            stopSharingBlock
        }
    }

    private func displayNameCard(showsSaveButton: Bool) -> some View {
        ZajednoDisplayNameCard(
            displayNameDraft: $displayNameDraft,
            isNameFieldFocused: $isNameFieldFocused,
            showsSaveButton: showsSaveButton,
            nameSavedFeedback: nameSavedFeedback,
            isWorking: store.zajedno.isWorking,
            l10n: l10n,
            palette: palette
        ) {
            saveDisplayName()
        }
    }

    private var stopSharingBlock: some View {
        ZajednoStopSharingBlock(
            isWorking: store.zajedno.isWorking,
            l10n: l10n,
            palette: palette
        ) {
            showStopConfirm = true
        }
    }

    private func saveDisplayName() {
        isNameFieldFocused = false
        saveNameTask?.cancel()
        saveNameTask = Task {
            let saved = await store.saveZajednoDisplayName(displayNameDraft)
            guard !Task.isCancelled, saved else { return }
            hasEditedName = false
            nameSavedFeedback = true
            nameFeedbackTask?.cancel()
            nameFeedbackTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(3))
                guard !Task.isCancelled else { return }
                nameSavedFeedback = false
            }
        }
    }

    private func syncDraftFromStore(force: Bool) {
        if !force && (isNameFieldFocused || hasEditedName) {
            return
        }
        let fromParticipant = ZajednoPresentation.currentParticipantName(in: store.zajedno.state)
        let candidate = fromParticipant ?? store.preferences.optionalCaregiverName ?? ""
        if force || displayNameDraft.isEmpty || fromParticipant != nil {
            displayNameDraft = ZajednoDisplayName.sanitized(candidate)
        }
    }

    private func showStatusBanner(_ message: String) {
        statusBannerTask?.cancel()
        statusBannerMessage = message
        statusBannerTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            guard !Task.isCancelled else { return }
            statusBannerMessage = nil
        }
    }
}
