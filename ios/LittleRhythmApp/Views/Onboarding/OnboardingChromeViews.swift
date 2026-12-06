import LittleRhythmCore
import SwiftUI

enum OnboardingStep: Int, Equatable {
    case cover = 0
    case profile = 1
    case feeding = 2
}

// MARK: - Top Controls (Calm Premium Pills & Animated Progress Bar)

struct OnboardingSkipPill: View {
    let title: String
    let palette: NurseryPalette
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
                .padding(.horizontal, NotebookSpacing.md)
                .frame(minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Capsule())
        }
        .buttonStyle(PressableButtonStyle())
        .background(Capsule().fill(palette.elevatedSurface))
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        .accessibilityIdentifier("onboarding.skip")
    }
}

struct OnboardingLanguagePill: View {
    let currentLocale: AppLocale
    let l10n: L10n
    let palette: NurseryPalette
    let onToggle: () -> Void

    var body: some View {
        Button(action: onToggle) {
            HStack(spacing: 6) {
                Text("SR")
                    .font(.footnote.weight(currentLocale == .srLatn ? .bold : .regular))
                    .foregroundStyle(currentLocale == .srLatn ? palette.primaryText : palette.secondaryText)
                Text("·")
                    .font(.footnote)
                    .foregroundStyle(palette.secondaryText)
                    .accessibilityHidden(true)
                Text("EN")
                    .font(.footnote.weight(currentLocale == .en ? .bold : .regular))
                    .foregroundStyle(currentLocale == .en ? palette.primaryText : palette.secondaryText)
            }
            .padding(.horizontal, NotebookSpacing.md)
            .frame(minHeight: NotebookSpacing.minHitTarget)
            .contentShape(Capsule())
            .accessibilityElement(children: .ignore)
        }
        .buttonStyle(PressableButtonStyle())
        .background(Capsule().fill(palette.elevatedSurface))
        .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        .accessibilityLabel(l10n.settingsLanguageLabel)
        .accessibilityValue(currentLocale == .srLatn ? "Srpski (latinica)" : "English")
        .accessibilityIdentifier("onboarding.language")
    }
}

struct OnboardingTopBar: View {
    let stepIndex: Int
    let totalSteps: Int
    let l10n: L10n
    let palette: NurseryPalette
    let onBack: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            HStack(spacing: 6) {
                ForEach(1...totalSteps, id: \.self) { index in
                    let isActive = index == stepIndex
                    let isCompleted = index <= stepIndex
                    Capsule()
                        .fill(isCompleted ? palette.accent : palette.border.opacity(0.7))
                        .frame(width: isActive ? 30 : 18, height: 4)
                }
            }
            .animation(reduceMotion ? .none : .spring(duration: 0.42, bounce: 0.14), value: stepIndex)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(l10n.onboardingStepProgress(current: stepIndex, total: totalSteps))

            HStack {
                backButton
                Spacer()
            }
        }
        .frame(minHeight: NotebookSpacing.minHitTarget)
    }

    private var backButton: some View {
        Button(action: onBack) {
            Image(systemName: "chevron.backward")
                .font(.body.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .frame(width: NotebookSpacing.minHitTarget, height: NotebookSpacing.minHitTarget)
                .contentShape(Circle())
        }
        .buttonStyle(PressableButtonStyle())
        .background(Circle().fill(palette.elevatedSurface))
        .overlay(Circle().stroke(palette.border, lineWidth: 1))
        .accessibilityLabel(l10n.onboardingBackAction)
        .accessibilityIdentifier("onboarding.back")
    }
}

struct OnboardingKeyboardDoneBar: View {
    let title: String
    let palette: NurseryPalette
    let onDone: () -> Void

    var body: some View {
        HStack {
            Spacer()
            Button(action: onDone) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(palette.primaryText)
                    .padding(.horizontal, NotebookSpacing.lg)
                    .frame(minHeight: NotebookSpacing.minHitTarget)
                    .contentShape(Capsule())
            }
            .buttonStyle(PressableButtonStyle())
            .background(Capsule().fill(palette.elevatedSurface))
            .overlay(Capsule().stroke(palette.border, lineWidth: 1))
        }
        .padding(.horizontal, NotebookSpacing.screenInset)
        .padding(.bottom, 10)
    }
}

// MARK: - Persistent Mascot Stage (Studio Ambient Glow + Reactions + Shared Flight)

struct OnboardingMascotStage: View {
    let state: MascotState
    let size: CGFloat
    let palette: NurseryPalette
    let namespace: Namespace.ID
    let tiltTrigger: Int
    let nodTrigger: Int
    let glowBoost: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isBreathing = false
    @State private var tiltAngle: Double = 0
    @State private var nodOffset: CGFloat = 0
    @State private var nodScale: CGFloat = 1.0
    @State private var purrCount = 0

    private var glowOpacity: Double {
        let base = palette.resolvedTheme == .night ? 0.09 : 0.08
        return glowBoost ? base + 0.05 : base
    }

    var body: some View {
        ZStack {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [palette.accent.opacity(glowOpacity), palette.accent.opacity(0)],
                        center: .center,
                        startRadius: size * 0.12,
                        endRadius: size * 0.72
                    )
                )
                .frame(width: size * 1.38, height: size * 1.38)
                .scaleEffect(isBreathing && !reduceMotion ? 1.04 : 0.98)
                .animation(reduceMotion ? .none : .smooth(duration: 0.45), value: glowBoost)

            MascotView(state: state, palette: palette, size: size, suppressContinuousMotion: true)
                .scaleEffect((isBreathing && !reduceMotion ? 1.018 : 1.0) * nodScale)
                .rotationEffect(.degrees(tiltAngle))
                .offset(y: nodOffset)
                .matchedGeometryEffect(id: "sharedLaunchMascot", in: namespace)
        }
        .frame(height: size + 8)
        .contentShape(Circle())
        .onTapGesture {
            purrCount += 1
            triggerGentleNod()
        }
        .haptic(.hedgehogPurr, trigger: purrCount)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 4.2).repeatForever(autoreverses: true)) {
                isBreathing = true
            }
        }
        .onChange(of: tiltTrigger) { _, _ in triggerFriendlyTilt() }
        .onChange(of: nodTrigger) { _, _ in triggerGentleNod() }
        .accessibilityHidden(true)
    }

    private func triggerFriendlyTilt() {
        guard !reduceMotion else { return }
        withAnimation(.snappy(duration: 0.18)) { tiltAngle = -3.2 }
        Task {
            try? await Task.sleep(for: .milliseconds(160))
            withAnimation(.spring(duration: 0.42, bounce: 0.18)) { tiltAngle = 0 }
        }
    }

    private func triggerGentleNod() {
        guard !reduceMotion else { return }
        withAnimation(.spring(duration: 0.24, bounce: 0.16)) {
            nodOffset = -4
            nodScale = 1.035
        }
        Task {
            try? await Task.sleep(for: .milliseconds(170))
            withAnimation(.spring(duration: 0.38, bounce: 0.12)) {
                nodOffset = 0
                nodScale = 1.0
            }
        }
    }
}

struct OnboardingQuietFooterButton: View {
    let title: String
    let id: String
    let palette: NurseryPalette
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(palette.secondaryText)
                .contentTransition(.opacity)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
        .accessibilityIdentifier(id)
    }
}

struct OnboardingFooterGradientBacking: View {
    let palette: NurseryPalette

    var body: some View {
        LinearGradient(
            colors: [palette.background.opacity(0), palette.background.opacity(0.95), palette.background],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea(edges: .bottom)
    }
}
