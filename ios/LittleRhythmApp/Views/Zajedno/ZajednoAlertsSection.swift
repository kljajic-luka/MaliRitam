import LittleRhythmCore
import SwiftUI

#if canImport(UIKit)
import UIKit
#endif

/// Opt-in `.passive` partner alert toggles (`D5`, Spec §2.2/§2.3). All default OFF.
struct ZajednoAlertsSection: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette

    private var l10n: L10n { store.l10n }

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.zajednoAlertsHeader)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(palette.secondaryText)
                .accessibilityAddTraits(.isHeader)

            VStack(spacing: 0) {
                alertToggleRow(
                    title: l10n.zajednoAlertsSleepStartToggle,
                    kind: .sleepStarted,
                    isOn: store.preferences.zajednoAlerts.sleepStarted,
                    identifier: "zajedno.alerts.sleepStarted"
                )
                NotebookHairlineDivider(palette: palette)
                alertToggleRow(
                    title: l10n.zajednoAlertsSleepEndToggle,
                    kind: .sleepEnded,
                    isOn: store.preferences.zajednoAlerts.sleepEnded,
                    identifier: "zajedno.alerts.sleepEnded"
                )
                NotebookHairlineDivider(palette: palette)
                alertToggleRow(
                    title: l10n.zajednoAlertsFeedEndToggle,
                    kind: .feedEnded,
                    isOn: store.preferences.zajednoAlerts.feedEnded,
                    identifier: "zajedno.alerts.feedEnded"
                )
                NotebookHairlineDivider(palette: palette)
                alertToggleRow(
                    title: l10n.zajednoAlertsDiaperToggle,
                    kind: .diaperLogged,
                    isOn: store.preferences.zajednoAlerts.diaperLogged,
                    identifier: "zajedno.alerts.diaperLogged"
                )
            }
            .notebookLedgerSurface(palette: palette)

            if store.preferences.zajednoAlerts.anyEnabled && store.zajedno.notificationPermissionState == .denied {
                deniedHelper
            }

            Text(l10n.zajednoAlertsFootnote)
                .calmCaption()
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.xs)
        }
    }

    private func alertToggleRow(
        title: String,
        kind: ZajednoAlertKind,
        isOn: Bool,
        identifier: String
    ) -> some View {
        Toggle(
            title,
            isOn: Binding(
                get: { isOn },
                set: { next in
                    Task { await store.setZajednoAlertEnabled(kind, isEnabled: next) }
                }
            )
        )
        .tint(palette.accent)
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.xs)
        .frame(minHeight: NotebookSpacing.actionRowMinHeight)
        .accessibilityIdentifier(identifier)
    }

    private var deniedHelper: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            Text(l10n.zajednoAlertsDeniedNote)
                .calmCaption()
                .foregroundStyle(palette.warningAccent)
                .fixedSize(horizontal: false, vertical: true)

            #if canImport(UIKit)
            if let settingsURL = URL(string: UIApplication.openSettingsURLString) {
                Button {
                    UIApplication.shared.open(settingsURL)
                } label: {
                    Text(l10n.zajednoOpenSystemSettingsAction)
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(palette.accent)
                        .frame(minHeight: NotebookSpacing.minHitTarget, alignment: .leading)
                }
                .accessibilityIdentifier("zajedno.alerts.openSettings")
            }
            #endif
        }
        .padding(.horizontal, NotebookSpacing.xs)
    }
}
