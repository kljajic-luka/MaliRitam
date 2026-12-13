import LittleRhythmCore
import SwiftUI

// MARK: - Screen 1 Content: Calm Cover Copy & Legal Reassurance

struct OnboardingCoverBody: View {
    let l10n: L10n
    let palette: NurseryPalette
    let hasAppeared: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: NotebookSpacing.md) {
            Text(l10n.onboardingCoverHeadline)
                .titleRounded(.title, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.opacity)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("onboarding.headline")
                .opacity(hasAppeared ? 1 : 0)
                .offset(y: hasAppeared || reduceMotion ? 0 : 10)
                .animation(
                    reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.52).delay(0.07),
                    value: hasAppeared
                )

            HStack(alignment: .top, spacing: NotebookSpacing.xs) {
                Image(systemName: "lock.shield")
                    .font(.footnote.weight(.medium))
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(palette.secondaryText)
                    .padding(.top, 2)
                    .accessibilityHidden(true)
                Text(l10n.onboardingCoverPrivacy)
                    .calmCaption(weight: .medium)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .contentTransition(.opacity)
            }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("onboarding.backupPrivacy")
            .opacity(hasAppeared ? 1 : 0)
            .offset(y: hasAppeared || reduceMotion ? 0 : 6)
            .animation(
                reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.52).delay(0.14),
                value: hasAppeared
            )

            legalLinksRow
                .opacity(hasAppeared ? 1 : 0)
                .animation(
                    reduceMotion ? .easeOut(duration: 0.2) : .smooth(duration: 0.52).delay(0.18),
                    value: hasAppeared
                )
        }
        .padding(.horizontal, NotebookSpacing.xs)
        .frame(maxWidth: .infinity)
    }

    @ViewBuilder
    private var legalLinksRow: some View {
        if let privacyURL = LittleRhythmPublicLinks.privacyPolicyURL,
            let termsURL = LittleRhythmPublicLinks.termsOfUseURL
        {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 0) {
                    legalPillLink(
                        title: l10n.settingsPrivacyPolicyLink,
                        url: privacyURL,
                        id: "onboarding.privacyLink"
                    )
                    legalPillLink(
                        title: l10n.settingsTermsOfUseLink,
                        url: termsURL,
                        id: "onboarding.termsLink"
                    )
                }
            } else {
                HStack(spacing: NotebookSpacing.xs) {
                    legalPillLink(
                        title: l10n.settingsPrivacyPolicyLink,
                        url: privacyURL,
                        id: "onboarding.privacyLink"
                    )
                    Text("·")
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                        .accessibilityHidden(true)
                    legalPillLink(
                        title: l10n.settingsTermsOfUseLink,
                        url: termsURL,
                        id: "onboarding.termsLink"
                    )
                }
            }
        }
    }

    private func legalPillLink(title: String, url: URL, id: String) -> some View {
        NightSafeLink(url: url, title: title, palette: palette, l10n: l10n) {
            Text(title)
                .calmCaption(weight: .medium)
                .foregroundStyle(palette.accent)
                .underline()
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, NotebookSpacing.xs)
                .frame(minWidth: NotebookSpacing.minHitTarget, minHeight: NotebookSpacing.minHitTarget)
                .background(Capsule().fill(palette.background))
                .contentShape(Rectangle())
        }
        .accessibilityIdentifier(id)
    }
}

// MARK: - Screen 2 Content: Baby's Name & Arrival Date

struct OnboardingProfileBody: View {
    @Binding var nicknameDraft: String
    @Binding var includeBirthDate: Bool
    @Binding var birthDateDraft: Date
    let isNameFocused: FocusState<Bool>.Binding
    let maxDate: Date
    let timeZone: TimeZone
    let l10n: L10n
    let palette: NurseryPalette
    let onFirstNameTyped: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var didReactToTyping = false

    private var trimmedName: String {
        nicknameDraft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(spacing: NotebookSpacing.lg) {
            Text(l10n.onboardingStep2Title)
                .titleRounded(.title2, weight: .semibold)
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            VStack(alignment: .leading, spacing: NotebookSpacing.md) {
                nameInputBlock
                birthDateCard
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var nameInputBlock: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return VStack(alignment: .leading, spacing: NotebookSpacing.xs) {
            TextField(
                "",
                text: $nicknameDraft,
                prompt: Text(l10n.onboardingNamePrompt).foregroundStyle(palette.secondaryText),
                axis: .horizontal
            )
            .focused(isNameFocused)
            .textInputAutocapitalization(.words)
            .autocorrectionDisabled()
            .submitLabel(.done)
            .onSubmit { isNameFocused.wrappedValue = false }
            .font(.body)
            .foregroundStyle(palette.primaryText)
            .padding(.horizontal, NotebookSpacing.md)
            .frame(minHeight: 52)
            .background(shape.fill(palette.elevatedSurface))
            .overlay(
                shape.stroke(
                    isNameFocused.wrappedValue ? palette.accent.opacity(0.8) : palette.border.opacity(0.65),
                    lineWidth: isNameFocused.wrappedValue ? 1.5 : 1
                )
            )
            .animation(reduceMotion ? .none : .snappy(duration: 0.22), value: isNameFocused.wrappedValue)
            .accessibilityLabel(l10n.onboardingNamePrompt)
            .accessibilityIdentifier("onboarding.nickname")
            .onChange(of: nicknameDraft) { _, updated in
                if updated.count > 32 { nicknameDraft = String(updated.prefix(32)) }
                let hasText = !updated.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                if hasText && !didReactToTyping {
                    didReactToTyping = true
                    onFirstNameTyped()
                } else if !hasText {
                    didReactToTyping = false
                }
            }

            if !trimmedName.isEmpty {
                Text(l10n.onboardingGreetingEcho(trimmedName))
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(palette.accent)
                    .padding(.horizontal, NotebookSpacing.xs)
                    .transition(.opacity.combined(with: .offset(y: -4)))
                    .animation(reduceMotion ? .none : .spring(duration: 0.34, bounce: 0.1), value: trimmedName)
            }
        }
    }

    private var birthDateCard: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return VStack(alignment: .leading, spacing: NotebookSpacing.sm) {
            Toggle(isOn: $includeBirthDate) {
                Text(l10n.onboardingBirthDateToggle)
                    .font(.body)
                    .foregroundStyle(palette.primaryText)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .tint(palette.accent)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .accessibilityIdentifier("onboarding.birthDateToggle")
            .onChange(of: includeBirthDate) { _, isOn in
                if isOn { isNameFocused.wrappedValue = false }
            }

            if includeBirthDate {
                NotebookHairlineDivider(palette: palette)
                HStack {
                    Spacer(minLength: 0)
                    DatePicker(
                        l10n.onboardingBirthDateToggle,
                        selection: $birthDateDraft,
                        in: ...maxDate,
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
                }
                .transition(.opacity.combined(with: .offset(y: -4)))
            }
        }
        .padding(.horizontal, NotebookSpacing.md)
        .padding(.vertical, NotebookSpacing.xs)
        .background(shape.fill(palette.elevatedSurface))
        .overlay(shape.stroke(palette.border.opacity(0.65), lineWidth: 1))
        .animation(reduceMotion ? .none : .smooth(duration: 0.3), value: includeBirthDate)
    }
}

// MARK: - Screen 3 Content: How Baby Feeds Right Now

struct OnboardingFeedingBody: View {
    @Binding var feedingMode: FeedingMode?
    let l10n: L10n
    let palette: NurseryPalette
    let onSelectMode: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: NotebookSpacing.lg) {
            VStack(spacing: NotebookSpacing.xs) {
                Text(l10n.onboardingStep3Title)
                    .titleRounded(.title2, weight: .semibold)
                    .foregroundStyle(palette.primaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)

                Text(l10n.onboardingStep3Subtitle)
                    .font(.subheadline)
                    .foregroundStyle(palette.secondaryText)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(spacing: NotebookSpacing.sm) {
                ForEach(FeedingMode.allCases, id: \.self) { mode in
                    feedingOptionCard(mode)
                }
            }
            .haptic(.selection, trigger: feedingMode)
            .animation(reduceMotion ? .none : .snappy(duration: 0.28, extraBounce: 0.06), value: feedingMode)
        }
        .frame(maxWidth: .infinity)
    }

    private func feedingOptionCard(_ mode: FeedingMode) -> some View {
        let isSelected = feedingMode == mode
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)
        return Button {
            feedingMode = mode
            onSelectMode()
        } label: {
            HStack(spacing: NotebookSpacing.md) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(l10n.feedingFocusName(mode))
                        .font(.body.weight(.semibold))
                        .foregroundStyle(palette.primaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(l10n.feedingFocusSubtitle(mode))
                        .calmCaption()
                        .foregroundStyle(palette.secondaryText)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: NotebookSpacing.xs)
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .symbolRenderingMode(.hierarchical)
                    .foregroundStyle(isSelected ? palette.accent : palette.border)
                    .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace))
                    .accessibilityHidden(true)
            }
            .padding(.horizontal, NotebookSpacing.md)
            .padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: 68, alignment: .leading)
            .background(
                shape.fill(isSelected ? palette.accent.opacity(0.11) : palette.elevatedSurface)
            )
            .overlay(
                shape.stroke(
                    isSelected ? palette.accent : palette.border.opacity(0.65),
                    lineWidth: isSelected ? 1.5 : 1
                )
            )
            .scaleEffect(isSelected && !reduceMotion ? 1.012 : 1.0)
            .contentShape(shape)
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("onboarding.feeding.\(mode.rawValue)")
    }
}
