import LittleRhythmCore
import SwiftUI

enum SaveMomentVariant: Sendable {
    case primary
    case secondary
    case quiet
}

/// Reusable ADR-025 durable save CTA shared across all capture sheets.
/// Runs `press` (`80 ms`, `0.97` scale), commits to SQLite first, and when `dismissOnCommit` is `true`
/// invokes `onCommittedDismiss()` immediately at `0 ms` so half-sheet clearance, Home `.numericText()`
/// roll, and the floating `UndoToastHost` pill read as one continuous gesture.
/// When `dismissOnCommit` is `false` (inline confirm), plays the `celebrate` morph with
/// `.symbolEffect(.replace.downUp.byLayer)` (or `160 ms` `.opacity` under Reduce Motion).
/// Note: Post-commit haptics and the single VoiceOver announcement are emitted by `AppStore`
/// strictly after durable SQLite commit, so this view never double-fires haptics or chatter.
struct SaveMomentButton: View {
    let title: String
    let palette: NurseryPalette
    var variant: SaveMomentVariant = .primary
    var idleSymbol: String? = "plus"
    var alignment: Alignment?
    var dismissOnCommit: Bool = true
    var isDisabled: Bool = false
    let onCommit: @MainActor () async -> Bool
    let onCommittedDismiss: @MainActor () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock

    @State private var isCommitting = false
    @State private var didSave = false
    @State private var celebrateTrigger = 0
    @State private var commitTask: Task<Void, Never>?

    private var resolvedCelebrate: ResolvedMotion {
        MotionResolver.resolve(.celebrate, reduceMotion: reduceMotion, clock: clock)
    }

    private var resolvedAlignment: Alignment {
        alignment ?? (variant == .secondary ? .leading : .center)
    }

    private var backgroundColor: Color {
        switch variant {
        case .primary: palette.accent
        case .secondary: palette.surface
        case .quiet: .clear
        }
    }

    private var foregroundColor: Color {
        switch variant {
        case .primary: palette.onAccentText
        case .secondary: palette.primaryText
        case .quiet: palette.secondaryText
        }
    }

    private var glyphColor: Color {
        variant == .primary ? palette.onAccentText : palette.accent
    }

    private var borderColor: Color {
        variant == .secondary ? palette.border : Color.clear
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: NotebookSpacing.controlCornerRadius, style: .continuous)

        Button {
            triggerCommitAndCelebrate()
        } label: {
            buttonContent
                .padding(.horizontal, NotebookSpacing.md)
                .padding(.vertical, NotebookSpacing.sm)
                .frame(maxWidth: .infinity, minHeight: minimumHeight, alignment: resolvedAlignment)
                .background(shape.fill(backgroundColor))
                .overlay(shape.stroke(borderColor, lineWidth: variant == .secondary ? 1 : 0))
                .contentShape(shape)
        }
        .buttonStyle(PressableButtonStyle())
        .disabled(isDisabled || isCommitting || didSave)
        .onDisappear {
            commitTask?.cancel()
            commitTask = nil
        }
    }

    private var minimumHeight: CGFloat {
        variant == .quiet ? NotebookSpacing.minHitTarget : NotebookSpacing.actionRowMinHeight
    }

    @ViewBuilder
    private var buttonContent: some View {
        if variant == .quiet || idleSymbol == nil {
            titleLabel
        } else if resolvedAlignment == .center {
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
            .font((variant == .quiet ? Font.subheadline : .headline).weight(.semibold))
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
            resolved.allowsSymbolReplace ? .symbolEffect(.replace.downUp.byLayer) : .opacity
        return Image(systemName: didSave ? "checkmark" : (idleSymbol ?? "plus"))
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
        commitTask?.cancel()
        commitTask = Task { @MainActor in
            let committed = await onCommit()
            guard committed, !Task.isCancelled else {
                isCommitting = false
                return
            }
            if dismissOnCommit {
                didSave = true
                onCommittedDismiss()
                return
            }
            withAnimation(resolvedCelebrate.animation) {
                didSave = true
            }
            if !reduceMotion {
                celebrateTrigger += 1
            }
            onCommittedDismiss()
        }
    }
}
