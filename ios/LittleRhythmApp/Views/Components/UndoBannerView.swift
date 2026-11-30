import LittleRhythmCore
import SwiftUI

/// Root-level Spec §4 floating thumb-zone Undo capsule host (`.overlay(alignment: .bottom).zIndex(999)`).
/// Manages `+110 ms` delayed spring entry, `240/260 ms` bounce-0 exit, upward rubber-banding (`c=0.55, d=60pt`),
/// downward drag/flick dismiss (`>= 24pt` = 25% of `96pt` travel, or `> 110 pt/s`) with `swipeDetent`,
/// timer pause-on-drag, and morphing.
struct UndoToastHost: View {
    @Bindable var store: AppStore
    let palette: NurseryPalette
    var bottomClearanceOverride: CGFloat?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.motionClock) private var clock

    @State private var presentedBanner: UndoBannerState?
    @State private var isVisible = false
    @State private var dragOffsetY: CGFloat = 0
    @State private var isDragging = false
    @State private var hasFiredDismissDetent = false
    @State private var previousDismissProgress: Double = 0
    @State private var isMorphPulsing = false
    @State private var lifecycleTask: Task<Void, Never>?
    @State private var pulseTask: Task<Void, Never>?

    private var toastSpec: ToastMotionSpec {
        MotionResolver.resolveToast(reduceMotion: reduceMotion, clock: clock)
    }

    private var bottomClearance: CGFloat {
        if let bottomClearanceOverride {
            return bottomClearanceOverride
        }
        return dynamicTypeSize.isAccessibilitySize ? 68 : 62
    }

    var body: some View {
        Group {
            if let banner = presentedBanner {
                UndoBannerView(
                    undoBanner: banner,
                    coalescedCount: store.undoToastState?.coalescedCount ?? 1,
                    l10n: store.l10n,
                    palette: palette,
                    onUndo: {
                        Task { await store.performUndo() }
                    }
                )
                .scaleEffect(
                    isVisible ? (isMorphPulsing ? 1.035 : 1.0) : toastSpec.enterScale,
                    anchor: .bottom
                )
                .offset(y: (isVisible ? 0 : CGFloat(toastSpec.enterOffsetY)) + dragOffsetY)
                .opacity(isVisible ? 1 : 0)
                .simultaneousGesture(dismissDragGesture)
                .padding(.horizontal, NotebookSpacing.screenInset)
                .padding(.bottom, bottomClearance)
            }
        }
        .onAppear {
            if let existing = store.undoBanner {
                presentedBanner = existing
                isVisible = true
            }
        }
        .onChange(of: store.undoBanner?.id) { _, _ in
            handleBannerChange(store.undoBanner)
        }
        .onChange(of: store.undoToastState?.pulseRevision) { oldValue, newValue in
            guard let oldValue, let newValue, newValue > oldValue, isVisible, !reduceMotion else { return }
            triggerMorphPulse()
        }
        .onDisappear {
            lifecycleTask?.cancel()
            pulseTask?.cancel()
        }
    }

    private var dismissDragGesture: some Gesture {
        DragGesture(minimumDistance: 16)
            .onChanged { value in
                guard abs(value.translation.height) > 6 || abs(value.translation.width) > 6 else { return }
                if !isDragging {
                    isDragging = true
                    hasFiredDismissDetent = false
                    previousDismissProgress = 0
                    store.pauseUndoTimer()
                }
                let rawY = Double(value.translation.height)
                dragOffsetY = CGFloat(toastSpec.rubberBandOffset(forRawDragY: rawY))
                let fullTravel =
                    toastSpec.dismissDragThresholdPoints / HapticPatternCatalog.swipeDetentProgressThreshold
                let progress = fullTravel > 0 ? max(0, rawY) / fullTravel : 0
                if !hasFiredDismissDetent
                    && HapticPatternCatalog.shouldFireSwipeDetent(
                        previousProgress: previousDismissProgress, currentProgress: progress
                    )
                {
                    hasFiredDismissDetent = true
                    NurseryHaptics.shared.playSwipeDetent(enabled: store.preferences.hapticsEnabled, clock: clock)
                }
                previousDismissProgress = progress
            }
            .onEnded { value in
                guard isDragging else { return }
                isDragging = false
                hasFiredDismissDetent = false
                previousDismissProgress = 0
                let shouldDismiss = toastSpec.shouldDismissOnDragEnd(
                    translationY: Double(value.translation.height),
                    velocityY: Double(value.velocity.height)
                )
                if shouldDismiss {
                    flickDismiss(from: value.translation.height)
                } else {
                    withAnimation(toastSpec.snapBackCurve.swiftUIAnimation) {
                        dragOffsetY = 0
                    }
                    store.resumeUndoTimer()
                }
            }
    }

    private func handleBannerChange(_ nextBanner: UndoBannerState?) {
        lifecycleTask?.cancel()
        let spec = toastSpec

        if let nextBanner {
            if presentedBanner != nil, isVisible {
                withAnimation(spec.enterCurve.swiftUIAnimation) {
                    presentedBanner = nextBanner
                    dragOffsetY = 0
                }
                return
            }
            presentedBanner = nextBanner
            dragOffsetY = 0
            isVisible = false
            let delayMs = Int((spec.entryDelaySeconds * 1000).rounded())
            lifecycleTask = Task { @MainActor in
                if delayMs > 0 {
                    try? await Task.sleep(for: .milliseconds(delayMs))
                }
                guard !Task.isCancelled, store.undoBanner?.id == nextBanner.id else { return }
                withAnimation(spec.enterCurve.swiftUIAnimation) {
                    isVisible = true
                }
            }
        } else if presentedBanner != nil {
            withAnimation(spec.exitCurve.swiftUIAnimation) {
                isVisible = false
                dragOffsetY = reduceMotion ? 0 : 12
            }
            let exitWaitMs = Int((spec.exitCurve.durationSeconds * 1000).rounded()) + 20
            lifecycleTask = Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(exitWaitMs))
                guard !Task.isCancelled, store.undoBanner == nil else { return }
                presentedBanner = nil
                dragOffsetY = 0
            }
        }
    }

    private func flickDismiss(from translationY: CGFloat) {
        lifecycleTask?.cancel()
        let spec = toastSpec
        withAnimation(spec.flickExitCurve.swiftUIAnimation) {
            isVisible = false
            dragOffsetY = reduceMotion ? 0 : max(48, translationY + 36)
        }
        store.dismissUndoBanner()
        lifecycleTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(240))
            guard !Task.isCancelled, store.undoBanner == nil else { return }
            presentedBanner = nil
            dragOffsetY = 0
        }
    }

    private func triggerMorphPulse() {
        pulseTask?.cancel()
        withAnimation(.easeOut(duration: 0.10)) {
            isMorphPulsing = true
        }
        pulseTask = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(120))
            guard !Task.isCancelled else { return }
            withAnimation(.spring(duration: 0.20, bounce: 0.0)) {
                isMorphPulsing = false
            }
        }
    }
}

/// Calm floating thumb-zone Undo capsule (`Hranjenje je sačuvano` / `Sačuvano` · `Poništi`)
/// shown after durable commits or deletes. Uses `#available(iOS 26, *)` `.glassEffect(.regular, in: .capsule)`
/// with Night v3 / Day opaque hairline capsule fallback on iOS 17–25.
/// Preserves `"Hranjenje je sačuvano"`, `"Sačuvano"`, and `"Poništi"` / `"Undo"` selectors.
struct UndoBannerView: View {
    let undoBanner: UndoBannerState
    var coalescedCount: Int = 1
    let l10n: L10n
    let palette: NurseryPalette
    let onUndo: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isCreationState: Bool {
        switch undoBanner {
        case .created, .careCreated: return true
        case .deleted, .careDeleted, .sleepTimerDiscarded, .feedTimerDiscarded: return false
        }
    }

    private var isFeedCreatedState: Bool {
        if case .created(let event) = undoBanner {
            return event.kind == .feed
        }
        return false
    }

    private var showsCoalescedCount: Bool {
        coalescedCount > 1 && !isFeedCreatedState
    }

    var body: some View {
        toastSurface {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
                        statusHeader
                        undoButton
                    }
                    .padding(.vertical, NotebookSpacing.xs)
                } else {
                    HStack(spacing: NotebookSpacing.sm) {
                        statusHeader
                        Spacer(minLength: 0)
                        undoButton
                            .layoutPriority(1)
                    }
                    .padding(.vertical, NotebookSpacing.xxs)
                }
            }
            .padding(.horizontal, NotebookSpacing.md)
            .frame(minHeight: NotebookSpacing.minHitTarget)
        }
    }

    @ViewBuilder
    private func toastSurface<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        if dynamicTypeSize.isAccessibilitySize {
            let shape = RoundedRectangle(cornerRadius: NotebookSpacing.tileCornerRadius, style: .continuous)
            content()
                .ritamFloatingSurface(palette: palette, in: shape)
        } else {
            content()
                .ritamFloatingSurface(palette: palette)
        }
    }

    private var statusHeader: some View {
        HStack(spacing: NotebookSpacing.xs) {
            Image(systemName: isCreationState ? "checkmark.circle.fill" : "arrow.uturn.backward.circle.fill")
                .font(.subheadline.weight(.semibold))
                .symbolRenderingMode(.hierarchical)
                .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                .foregroundStyle(palette.accent)
                .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
                .accessibilityHidden(true)
            Text(l10n.undoBannerTitle(for: undoBanner))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            if showsCoalescedCount {
                Text("×\(coalescedCount)")
                    .font(.caption.weight(.semibold))
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .motion(.number, value: coalescedCount)
            }
        }
    }

    private var undoButton: some View {
        Button(action: onUndo) {
            Text(l10n.undoBannerActionTitle(for: undoBanner))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.accent)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 56, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}
