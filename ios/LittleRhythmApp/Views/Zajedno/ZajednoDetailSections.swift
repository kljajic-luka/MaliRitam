import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

struct ZajednoParticipantsCard: View {
    let summary: ZajednoShareSummary
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.zajednoParticipantsHeader)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                ForEach(summary.participants) { participant in
                    if participant.id != summary.participants.first?.id {
                        NotebookHairlineDivider(palette: palette)
                    }
                    participantRow(participant)
                }

                if let syncedAt = summary.lastSyncedAtUtc {
                    NotebookHairlineDivider(palette: palette)
                    let clockText = ZajednoPresentation.formatClock24(syncedAt, in: timeZone)
                    Text(l10n.zajednoFreshnessLine(clock: clockText))
                        .calmCaption()
                        .monospacedDigit()
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(NotebookSpacing.md)
                }
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    @ViewBuilder
    private func participantRow(_ participant: ZajednoParticipant) -> some View {
        let cleanName = ZajednoDisplayName.sanitized(participant.displayName)
        let title = cleanName.isEmpty ? l10n.zajednoDisplayNamePlaceholder : cleanName
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                    participantLabel(participant, title: title)
                    if participant.isCurrentDevice {
                        currentPhoneTag
                    }
                }
            } else {
                HStack(spacing: NotebookSpacing.sm) {
                    participantLabel(participant, title: title)
                    Spacer(minLength: NotebookSpacing.xs)
                    if participant.isCurrentDevice {
                        currentPhoneTag
                    }
                }
            }
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func participantLabel(_ participant: ZajednoParticipant, title: String) -> some View {
        HStack(alignment: .top, spacing: NotebookSpacing.sm) {
            Image(systemName: participant.isCurrentDevice ? "iphone" : "person.fill")
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private var currentPhoneTag: some View {
        Text(l10n.zajednoThisPhoneTag)
            .calmCaption()
            .foregroundStyle(palette.secondaryText)
            .fixedSize(horizontal: false, vertical: true)
    }
}

struct ZajednoDisplayNameCard: View {
    @Binding var displayNameDraft: String
    @FocusState.Binding var isNameFieldFocused: Bool
    let showsSaveButton: Bool
    let nameSavedFeedback: Bool
    let isWorking: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onSave: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.zajednoDisplayNamePrompt)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            if showsSaveButton && dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    nameField
                    saveNameButton
                }
            } else if showsSaveButton {
                HStack(spacing: NotebookSpacing.xs) {
                    nameField
                    saveNameButton
                }
            } else {
                nameField
            }

            if nameSavedFeedback {
                Text(l10n.zajednoDisplayNameSaved)
                    .calmCaption()
                    .foregroundStyle(palette.accent)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
                    .accessibilityIdentifier("zajedno.displayName.savedConfirmation")
            }

            Text(l10n.zajednoDisplayNameFootnote)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
        .motion(.select, value: nameSavedFeedback)
    }

    private var nameField: some View {
        notebookTextField(
            l10n.zajednoDisplayNamePlaceholder,
            text: $displayNameDraft,
            palette: palette,
            axis: .horizontal
        )
        .focused($isNameFieldFocused)
        .submitLabel(.done)
        .onSubmit {
            if showsSaveButton {
                onSave()
            } else {
                isNameFieldFocused = false
            }
        }
        .onChange(of: displayNameDraft) { _, updated in
            if updated.count > ZajednoDisplayName.maxLength {
                displayNameDraft = String(updated.prefix(ZajednoDisplayName.maxLength))
            }
        }
        .accessibilityLabel(l10n.zajednoDisplayNamePrompt)
        .accessibilityIdentifier("zajedno.displayName.field")
    }

    private var saveNameButton: some View {
        Button(l10n.saveAction, action: onSave)
            .buttonStyle(
                NurseryChipButtonStyle(
                    palette: palette,
                    isSelected: nameSavedFeedback,
                    accent: palette.accent
                )
            )
            .disabled(ZajednoDisplayName.sanitized(displayNameDraft).isEmpty || isWorking)
            .motion(.select, value: nameSavedFeedback)
            .accessibilityIdentifier("zajedno.displayName.save")
    }
}

struct ZajednoUnavailableSection: View {
    let reason: ZajednoUnavailableReason
    let isWorking: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onRetry: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.openURL) private var openURL

    var body: some View {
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

            Button(action: onRetry) {
                HStack(spacing: NotebookSpacing.xs) {
                    if isWorking {
                        ProgressView()
                            .tint(palette.accent)
                    }
                    Text(l10n.zajednoRetryAction)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.accent
                )
            )
            .disabled(isWorking)
            .accessibilityLabel(l10n.zajednoRetryAction)
            .accessibilityIdentifier("zajedno.retry.button")

            if reason == .noICloudAccount || reason == .restricted {
                #if canImport(UIKit)
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) {
                        openURL(url)
                    }
                } label: {
                    Text(l10n.openDeviceSettingsAction)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                .buttonStyle(
                    NotebookSecondaryActionRowStyle(
                        palette: palette,
                        minHeight: NotebookSpacing.actionRowMinHeight,
                        foregroundColor: palette.accent
                    )
                )
                .accessibilityIdentifier("zajedno.openSettings.button")
                #endif
            }
        }
    }
}

struct ZajednoStopSharingBlock: View {
    let isWorking: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onRequestStop: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Button(action: onRequestStop) {
                Text(l10n.zajednoStopSharingAction)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .buttonStyle(
                NotebookSecondaryActionRowStyle(
                    palette: palette,
                    minHeight: NotebookSpacing.actionRowMinHeight,
                    foregroundColor: palette.warningAccent,
                    borderColor: palette.warningAccent
                )
            )
            .disabled(isWorking)
            .accessibilityIdentifier("zajedno.stopSharing.button")

            Text(l10n.zajednoStopSharingKeepCopyNote)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.xs)
        }
    }
}
