import LittleRhythmCore
import SwiftUI

enum SaveMomentVariant: Sendable {
    case primary
    case secondary
}

/// Reusable ADR-024 durable save CTA shared across all capture sheets.
/// Runs `press` (0.96 scale), commits to SQLite first, then morphs `plus` -> `checkmark`
/// with `celebrate` keyframes (`1 -> 1.12 -> 0.98 -> 1`, Night Calm damped, `<= 0.7 s`)
/// before dismissing. Under Reduce Motion, crossfades to `checkmark` (`0.2 s`, no scale).
/// Note: Post-commit haptics and the single VoiceOver announcement are emitted by `AppStore`
/// strictly after durable SQLite commit, so this view never double-fires haptics or chatter.
/// Optional mascot save-moment peek (ADR-024) stays a no-op slot until Session 11.
struct SaveMomentButton: View {
    let title: String
    let palette: NurseryPalette
    var variant: SaveMomentVariant = .primary
    var idleSymbol: String = "plus"
    var alignment: Alignment?
    var isDisabled: Bool = false
    let onCommit: @MainActor () async -> Bool
    let onCommittedDismiss: @MainActor () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var isCommitting = false
    @State private var didSave = false
    @State private var celebrateTrigger = 0
    @State private var dismissTask: Task<Void, Never>?

    private var resolvedCelebrate: ResolvedMotion {
        MotionResolver.resolve(.celebrate, reduceMotion: reduceMotion, clock: clock)
    }

    private var resolvedAlignment: Alignment {
        alignment ?? (variant == .primary ? .center : .leading)
    }

    private var backgroundColor: Color {
        variant == .primary ? palette.accent : palette.surface
    }

    private var foregroundColor: Color {
        variant == .primary ? palette.onAccentText : palette.primaryText
    }

    private var glyphColor: Color {
        variant == .primary ? palette.onAccentText : palette.accent
    }

    private var borderColor: Color {
        variant == .primary ? Color.clear : palette.border
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)

        Button {
            triggerCommitAndCelebrate()
        } label: {
            buttonContent
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: NotebookSpacing.actionRowMinHeight, alignment: resolvedAlignment)
                .background(shape.fill(backgroundColor))
                .overlay(shape.stroke(borderColor, lineWidth: variant == .primary ? 0 : 1))
                .contentShape(shape)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isDisabled || isCommitting || didSave)
        .onDisappear {
            dismissTask?.cancel()
            dismissTask = nil
        }
    }

    @ViewBuilder
    private var buttonContent: some View {
        if resolvedAlignment == .center {
            HStack(spacing: NotebookSpacing.xs) {
                morphingGlyph
                titleLabel
            }
        } else {
            HStack(spacing: NotebookSpacing.sm) {
                titleLabel
                Spacer(minLength: NotebookSpacing.xs)
                morphingGlyph
            }
        }
    }

    private var titleLabel: some View {
        Text(title)
            .font(.headline.weight(.semibold))
            .foregroundStyle(foregroundColor)
            .multilineTextAlignment(resolvedAlignment == .center ? .center : .leading)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    private struct CelebrateKeyframes: Sendable {
        var scale: Double = 1.0
    }

    private var morphingGlyph: some View {
        let resolved = resolvedCelebrate
        let isReduceMotion = resolved.reduceMotion
        let bounce = resolved.springBounce ?? 0
        let symbolTransition: ContentTransition =
            resolved.allowsSymbolReplace ? .symbolEffect(.replace) : .opacity
        return Image(systemName: didSave ? "checkmark" : idleSymbol)
            .font(.headline.weight(.semibold))
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .foregroundStyle(glyphColor)
            .contentTransition(symbolTransition)
            .animation(resolved.animation, value: didSave)
            .keyframeAnimator(initialValue: CelebrateKeyframes(), trigger: celebrateTrigger) { content, values in
                content.scaleEffect(isReduceMotion ? 1.0 : values.scale)
            } keyframes: { _ in
                KeyframeTrack(\.scale) {
                    SpringKeyframe(1.12, duration: 0.14, spring: Spring(duration: 0.20, bounce: bounce))
                    SpringKeyframe(0.98, duration: 0.14, spring: Spring(duration: 0.18, bounce: bounce * 0.5))
                    SpringKeyframe(1.0, duration: 0.14, spring: Spring(duration: 0.16, bounce: 0))
                }
            }
            .accessibilityHidden(true)
    }

    @MainActor
    private func triggerCommitAndCelebrate() {
        guard !isCommitting, !didSave, !isDisabled else { return }
        isCommitting = true
        dismissTask?.cancel()
        dismissTask = Task { @MainActor in
            let committed = await onCommit()
            guard committed, !Task.isCancelled else {
                isCommitting = false
                return
            }
            withAnimation(resolvedCelebrate.animation) {
                didSave = true
            }
            if !reduceMotion {
                celebrateTrigger += 1
            }
            let holdMilliseconds = reduceMotion ? 200 : 420
            try? await Task.sleep(for: .milliseconds(holdMilliseconds))
            guard !Task.isCancelled else { return }
            onCommittedDismiss()
        }
    }
}
