import LittleRhythmCore
import SwiftUI

/// Full `Podešavanja → Zajedno` screen: invite flow, display name, connected phones, and stop sharing.
public struct ZajednoDetailView: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var displayNameDraft: String = ""
    @State private var nameSavedFeedback: Bool = false
    @State private var showStopConfirm: Bool = false
    @State private var nameFeedbackTask: Task<Void, Never>?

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

                switch zajedno.state {
                case .off:
                    offSection
                case .unavailable(let reason):
                    unavailableSection(reason: reason)
                case .waitingForPartner:
                    waitingSection
                case .sharing(let summary):
                    sharingSection(summary: summary)
                }
            }
            .padding(.horizontal, NotebookSpacing.screenInset)
            .padding(.vertical, NotebookSpacing.md)
        }
        .background(palette.background)
        .navigationTitle(l10n.zajednoTitle)
        #if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .onAppear { syncDraftFromStore() }
        .onChange(of: zajedno.state) { _, _ in syncDraftFromStore() }
        .onDisappear { nameFeedbackTask?.cancel() }
        .sheet(isPresented: $zajedno.isShareSheetPresented) {
            ZajednoShareSheetView(store: store, palette: palette)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
                .ritamSheetPresentation(palette: palette)
                .tint(palette.accent)
                .hapticsEnabled(store.preferences.hapticsEnabled)
                .motionClock(store.clock)
        }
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

    private var offSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                if dynamicTypeSize < .accessibility3 {
                    MascotView(
                        state: palette.resolvedTheme == .night ? .sleeping : .wave,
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
                Task { await store.enableZajednoAndOpenInvite(displayName: displayNameDraft) }
            } label: {
                Text(l10n.zajednoInviteAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText
                )
            )
            .disabled(store.zajedno.isWorking)
            .accessibilityIdentifier("zajedno.invite.button")
        }
    }

    private func unavailableSection(reason: ZajednoUnavailableReason) -> some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
                if dynamicTypeSize < .accessibility3 {
                    MascotView(state: .privacy, palette: palette, size: 76)
                        .accessibilityHidden(true)
                }

                Text(l10n.zajednoUnavailableMessage(for: reason))
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)
            .accessibilityIdentifier("zajedno.unavailable.card")

            Button {
                Task { await store.refreshZajedno() }
            } label: {
                Text(l10n.zajednoRetryAction)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.accent
                )
            )
            .accessibilityIdentifier("zajedno.retry.button")
        }
    }

    private var waitingSection: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.md) {
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.zajednoWaitingTitle)
                    .titleRounded(.headline)
                    .foregroundStyle(palette.primaryText)

                Text(l10n.zajednoWaitingBody)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .nurseryCard(palette: palette)

            displayNameCard(showsSaveButton: true)

            Button {
                store.zajedno.isShareSheetPresented = true
            } label: {
                Text(l10n.zajednoResendInviteAction)
            }
            .buttonStyle(
                NurseryPrimaryButtonStyle(
                    backgroundColor: palette.accent,
                    foregroundColor: palette.onAccentText
                )
            )
            .accessibilityIdentifier("zajedno.resendInvite.button")

            stopSharingBlock
        }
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
        Task {
            let saved = await store.saveZajednoDisplayName(displayNameDraft)
            guard saved else { return }
            nameSavedFeedback = true
            nameFeedbackTask?.cancel()
            nameFeedbackTask = Task { @MainActor in
                try? await Task.sleep(for: .seconds(2))
                guard !Task.isCancelled else { return }
                nameSavedFeedback = false
            }
        }
    }

    private func syncDraftFromStore() {
        let fromParticipant = ZajednoPresentation.currentParticipantName(in: store.zajedno.state)
        let candidate = fromParticipant ?? store.preferences.optionalCaregiverName ?? ""
        if displayNameDraft.isEmpty || fromParticipant != nil {
            displayNameDraft = ZajednoDisplayName.sanitized(candidate)
        }
    }
}
