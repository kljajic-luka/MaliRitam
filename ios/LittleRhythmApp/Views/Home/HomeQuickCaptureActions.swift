import SwiftUI

struct HomeQuickCaptureActions: View {
    let hasActiveSleep: Bool
    let l10n: L10n
    let palette: NurseryPalette
    let onOpenCapture: (CaptureSheetKind) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: NotebookSpacing.sm) {
            feedButton
            diaperButton
            sleepButton
        }
    }

    private var feedButton: some View {
        Button {
            onOpenCapture(.feed)
        } label: {
            HStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "drop.fill")
                    .accessibilityHidden(true)
                Text(l10n.actionFeed)
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(
            NurseryPrimaryButtonStyle(
                backgroundColor: palette.accent,
                foregroundColor: palette.onAccentText,
                minHeight: NotebookSpacing.actionRowMinHeight
            )
        )
        .accessibilityIdentifier("home.action.feed")
    }

    private var diaperButton: some View {
        Button {
            onOpenCapture(.diaper)
        } label: {
            HStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "leaf")
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                Text(l10n.actionDiaper)
                Spacer(minLength: 0)
            }
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: NotebookSpacing.actionRowMinHeight
            )
        )
        .accessibilityIdentifier("home.action.diaper")
    }

    private var sleepButton: some View {
        Button {
            onOpenCapture(hasActiveSleep ? .editActiveSleep : .sleep)
        } label: {
            sleepButtonLabel
        }
        .buttonStyle(
            NotebookSecondaryActionRowStyle(
                palette: palette,
                minHeight: NotebookSpacing.actionRowMinHeight
            )
        )
        .accessibilityIdentifier("home.action.sleep")
    }

    @ViewBuilder
    private var sleepButtonLabel: some View {
        let secondaryText = hasActiveSleep ? l10n.sleepAdjustStartAction : l10n.sleepModeTimer

        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                HStack(spacing: NotebookSpacing.sm) {
                    Image(systemName: "moon.zzz")
                        .foregroundStyle(palette.accent)
                        .accessibilityHidden(true)
                    Text(l10n.actionSleep)
                }
                Text(secondaryText)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                Image(systemName: "moon.zzz")
                    .foregroundStyle(palette.accent)
                    .accessibilityHidden(true)
                Text(l10n.actionSleep)
                Spacer(minLength: NotebookSpacing.xs)
                Text(secondaryText)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
            }
        }
    }
}
