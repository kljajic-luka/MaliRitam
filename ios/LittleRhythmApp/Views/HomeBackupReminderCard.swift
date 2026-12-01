import SwiftUI

/// Gentle, dismissible, daytime-only inline reminder below the fold on `HomeView` (`ADR-032`, Roadmap S5).
/// Reuses the `ADR-020` last-backup status line and never appears during night hours or active timers.
public struct HomeBackupReminderCard: View {
    let l10n: L10n
    let palette: NurseryPalette
    let lastBackupExportedAtUtc: Date?
    let timeZone: TimeZone
    let onPrepareBackup: () -> Void
    let onDismiss: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(
        l10n: L10n,
        palette: NurseryPalette,
        lastBackupExportedAtUtc: Date?,
        timeZone: TimeZone,
        onPrepareBackup: @escaping () -> Void,
        onDismiss: @escaping () -> Void
    ) {
        self.l10n = l10n
        self.palette = palette
        self.lastBackupExportedAtUtc = lastBackupExportedAtUtc
        self.timeZone = timeZone
        self.onPrepareBackup = onPrepareBackup
        self.onDismiss = onDismiss
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.homeBackupReminderTitle)
                .titleRounded(.subheadline)
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            Text(l10n.homeBackupReminderBody)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .lineSpacing(2)
                .fixedSize(horizontal: false, vertical: true)

            Text(l10n.lastBackupStatusText(date: lastBackupExportedAtUtc, timeZone: timeZone))
                .font(.footnote.weight(.medium))
                .monospacedDigit()
                .foregroundStyle(palette.primaryText)
                .fixedSize(horizontal: false, vertical: true)

            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: NotebookSpacing.xs) {
                    prepareBackupButton
                    dismissButton
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    prepareBackupButton
                    dismissButton
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .nurseryCard(palette: palette)
        .accessibilityIdentifier("home.backupReminder")
    }

    private var prepareBackupButton: some View {
        Button(action: onPrepareBackup) {
            Text(l10n.homeBackupReminderOpenAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: true,
                accent: palette.accent
            )
        )
        .accessibilityIdentifier("home.backupReminder.open")
    }

    private var dismissButton: some View {
        Button(action: onDismiss) {
            Text(l10n.homeBackupReminderDismissAction)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(
            NurseryChipButtonStyle(
                palette: palette,
                isSelected: false,
                accent: palette.accent
            )
        )
        .accessibilityIdentifier("home.backupReminder.dismiss")
    }
}
