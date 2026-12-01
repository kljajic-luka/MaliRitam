import LittleRhythmCore
import SwiftUI

struct OnboardingProfileFields: View {
    @Binding var nicknameDraft: String
    @Binding var includeBirthDate: Bool
    @Binding var birthDateDraft: Date
    let maxDate: Date
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette

    var body: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Text(l10n.onboardingGiftName)
                .font(.subheadline)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityHidden(true)
            notebookTextField(
                l10n.settingsNicknamePlaceholder, text: $nicknameDraft, palette: palette, axis: .horizontal
            )
            .accessibilityLabel(l10n.onboardingGiftName)
            .accessibilityIdentifier("onboarding.nickname")
            .onChange(of: nicknameDraft) { _, updated in
                if updated.count > 32 { nicknameDraft = String(updated.prefix(32)) }
            }

            Toggle(isOn: $includeBirthDate) {
                Text(l10n.onboardingBirthDateToggle)
                    .font(.subheadline)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .accessibilityIdentifier("onboarding.birthDateToggle")

            if includeBirthDate {
                DatePicker(
                    l10n.onboardingBirthDateToggle, selection: $birthDateDraft, in: ...maxDate,
                    displayedComponents: .date
                )
                .labelsHidden()
                .accessibilityLabel(l10n.onboardingBirthDateLabel)
                .accessibilityIdentifier("onboarding.birthDate")
                .datePickerStyle(.compact)
                .environment(\.locale, Locale(identifier: l10n.locale.rawValue))
                .environment(\.calendar, Calendar(identifier: .gregorian))
                .environment(\.timeZone, timeZone)
                .tint(palette.accent)
                .frame(minHeight: NotebookSpacing.minHitTarget)
            }
        }
        .padding(NotebookSpacing.sm)
        .notebookLedgerSurface(palette: palette)
    }
}
