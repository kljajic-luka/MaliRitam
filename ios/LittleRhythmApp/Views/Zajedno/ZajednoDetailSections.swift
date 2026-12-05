import LittleRhythmCore
import SwiftUI

struct ZajednoParticipantsCard: View {
    let summary: ZajednoShareSummary
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.zajednoParticipantsHeader)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)

            VStack(spacing: 0) {
                ForEach(Array(summary.participants.enumerated()), id: \.element.id) { index, participant in
                    if index > 0 {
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
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(NotebookSpacing.md)
                }
            }
            .notebookLedgerSurface(palette: palette)
        }
    }

    private func participantRow(_ participant: ZajednoParticipant) -> some View {
        let cleanName = ZajednoDisplayName.sanitized(participant.displayName)
        let title = cleanName.isEmpty ? l10n.zajednoDisplayNamePlaceholder : cleanName
        return HStack(spacing: NotebookSpacing.sm) {
            Image(systemName: participant.isCurrentDevice ? "iphone" : "person.fill")
                .font(.subheadline.weight(.regular))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(palette.accent)
                .accessibilityHidden(true)

            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)

            Spacer(minLength: NotebookSpacing.xs)

            if participant.isCurrentDevice {
                Text(l10n.zajednoThisPhoneTag)
                    .calmCaption()
                    .foregroundStyle(palette.secondaryText)
            }
        }
        .padding(NotebookSpacing.md)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ZajednoDisplayNameCard: View {
    @Binding var displayNameDraft: String
    let showsSaveButton: Bool
    let nameSavedFeedback: Bool
    let isWorking: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onSave: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.zajednoDisplayNamePrompt)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.primaryText)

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

            Text(l10n.zajednoDisplayNameFootnote)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
    }

    private var nameField: some View {
        notebookTextField(
            l10n.zajednoDisplayNamePlaceholder,
            text: $displayNameDraft,
            palette: palette,
            axis: .horizontal
        )
        .accessibilityIdentifier("zajedno.displayName.field")
    }

    private var saveNameButton: some View {
        Button(nameSavedFeedback ? l10n.zajednoDisplayNameSaved : l10n.saveAction, action: onSave)
            .buttonStyle(
                NurseryChipButtonStyle(
                    palette: palette,
                    isSelected: nameSavedFeedback,
                    accent: palette.accent
                )
            )
            .disabled(ZajednoDisplayName.sanitized(displayNameDraft).isEmpty || isWorking)
            .accessibilityIdentifier("zajedno.displayName.save")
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
