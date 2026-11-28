import LittleRhythmCore
import SwiftUI

enum OnboardingStep: Int, CaseIterable, Hashable, Sendable {
    case welcome, profile
    var next: OnboardingStep? { OnboardingStep(rawValue: rawValue + 1) }
    var previous: OnboardingStep? { OnboardingStep(rawValue: rawValue - 1) }
}

/// Step 1: Circadian Welcome (ADR-027) merged with a concise, scannable local-only privacy promise.
struct OnboardingWelcomeStep: View {
    let l10n: L10n
    let palette: NurseryPalette
    let now: Date
    let timeZone: TimeZone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let period = CircadianWelcomeResolver.period(for: now, in: timeZone)
        let localTime = CircadianWelcomeResolver.formattedLocalTime(now, in: timeZone)
        VStack(spacing: NotebookSpacing.lg) {
            MascotView(
                state: period == .lateNight ? .sleeping : .wave,
                palette: palette,
                size: dynamicTypeSize.isAccessibilitySize ? 96 : 136
            )
            .padding(.top, dynamicTypeSize.isAccessibilitySize ? NotebookSpacing.xs : NotebookSpacing.sm)

            VStack(spacing: NotebookSpacing.xs) {
                Text(l10n.appName)
                    .titleRounded(.largeTitle, weight: .bold)
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)

                Text(l10n.onboardingCircadianWelcome(period: period, localTime: localTime))
                    .font(.body)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, NotebookSpacing.xs)

            privacySummarySurface
        }
        .frame(maxWidth: .infinity)
    }

    private var privacySummarySurface: some View {
        VStack(alignment: .leading, spacing: 0) {
            promiseRow(
                symbol: "lock.fill",
                chipFill: palette.tintDiaper,
                chipInk: palette.tintDiaperInk,
                title: l10n.onboardingPrivacyTitle,
                body: l10n.onboardingBulletLocalBody
            )
            NotebookHairlineDivider(palette: palette)
            promiseRow(
                symbol: "book.closed.fill",
                chipFill: palette.tintSleep,
                chipInk: palette.tintSleepInk,
                title: l10n.onboardingBulletSparseTitle,
                body: l10n.onboardingBulletSparseBody
            )
            NotebookHairlineDivider(palette: palette)
            Text(l10n.healthDisclaimer)
                .font(.footnote)
                .foregroundStyle(palette.secondaryText)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
        }
        .notebookLedgerSurface(palette: palette)
    }

    private func promiseRow(symbol: String, chipFill: Color, chipInk: Color, title: String, body: String) -> some View {
        let layout =
            dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: NotebookSpacing.xs))
            : AnyLayout(HStackLayout(alignment: .top, spacing: NotebookSpacing.sm))
        return layout {
            ZStack {
                Circle().fill(chipFill)
                Image(systemName: symbol)
                    .font(.subheadline.weight(.regular))
                    .symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(chipInk)
                    .accessibilityHidden(true)
            }
            .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
                Text(body)
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.sm)
        .accessibilityElement(children: .combine)
    }
}

/// Step 2: Optional baby nickname and birth date, keeping first-run setup under 30 seconds.
struct OnboardingProfileStep: View {
    @Binding var nicknameDraft: String
    @Binding var includeBirthDate: Bool
    @Binding var birthDateDraft: Date
    let maxDate: Date
    let l10n: L10n
    let palette: NurseryPalette
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: NotebookSpacing.lg) {
            MascotView(state: .idle, palette: palette, size: dynamicTypeSize.isAccessibilitySize ? 88 : 124)

            VStack(spacing: NotebookSpacing.xs) {
                Text(l10n.onboardingProfileTitle)
                    .titleRounded(.title2, weight: .bold)
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(l10n.onboardingProfileSubtitle)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 0) {
                VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
                    Text(l10n.settingsNicknameLabel)
                        .font(.subheadline)
                        .foregroundStyle(palette.secondaryText)
                        .fixedSize(horizontal: false, vertical: true)
                    notebookTextField(
                        l10n.settingsNicknamePlaceholder, text: $nicknameDraft, palette: palette, axis: .horizontal
                    )
                    .accessibilityIdentifier("onboarding.nickname")
                    .onChange(of: nicknameDraft) { _, updated in
                        if updated.count > 32 { nicknameDraft = String(updated.prefix(32)) }
                    }
                }
                .padding(NotebookSpacing.md)

                NotebookHairlineDivider(palette: palette)

                VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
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
                            l10n.onboardingBirthDateLabel,
                            selection: $birthDateDraft,
                            in: ...maxDate,
                            displayedComponents: .date
                        )
                        .datePickerStyle(.compact)
                        .tint(palette.accent)
                        .foregroundStyle(palette.primaryText)
                    }
                }
                .padding(NotebookSpacing.md)
                .motion(.select, value: includeBirthDate)
            }
            .notebookLedgerSurface(palette: palette)
        }
        .frame(maxWidth: .infinity)
    }
}
