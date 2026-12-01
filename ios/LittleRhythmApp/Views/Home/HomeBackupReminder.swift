import LittleRhythmCore
import SwiftUI

/// A passive Home reminder that links to the existing export sheet.
struct HomeBackupReminder: View {
    let store: AppStore
    let palette: NurseryPalette
    let now: Date
    let onOpenBackup: () -> Void

    @AppStorage(AppStore.backupReminderDismissalKey) private var isDismissed = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    private var isEligible: Bool {
        store.canPersistUserWrites && store.home.activeSleep == nil && store.home.activeFeed == nil
            && BackupReminderEligibility.isEligible(
                now: now,
                timeZone: store.currentTimeZone,
                hasRecords: store.history.contains { !$0.isDeleted } || store.careEntries.contains { !$0.isDeleted },
                lastBackupExportedAtUtc: store.preferences.lastBackupExportedAtUtc,
                isDismissed: isDismissed
            )
    }

    var body: some View {
        if isEligible {
            let l10n = store.l10n
            let actions =
                dynamicTypeSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(spacing: NotebookSpacing.xs))
                : AnyLayout(HStackLayout(spacing: NotebookSpacing.xs))
            VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                Text(l10n.homeBackupReminderBody)
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("home.backupReminder.body")

                Text(
                    l10n.lastBackupStatusText(
                        date: store.preferences.lastBackupExportedAtUtc,
                        timeZone: store.currentTimeZone
                    )
                )
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)

                actions {
                    reminderButton(l10n.homeBackupReminderOpenAction, isSelected: true, action: onOpenBackup)
                        .accessibilityIdentifier("home.backupReminder.open")
                    reminderButton(l10n.homeBackupReminderDismissAction, isSelected: false) {
                        isDismissed = true
                    }
                    .accessibilityIdentifier("home.backupReminder.dismiss")
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func reminderButton(_ title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title).frame(maxWidth: .infinity)
        }
        .buttonStyle(NurseryChipButtonStyle(palette: palette, isSelected: isSelected, accent: palette.accent))
    }
}
