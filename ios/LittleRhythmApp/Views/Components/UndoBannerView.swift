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
    /// Home asks for a paper strip behind the pill when it would otherwise lie over text (`FD #32` Q3).
    var showsPaperBacking = false
    /// Opens what the pill names. Called only while the store still shows that same result.
    var onEdit: (UndoBannerState) -> Void = { _ in }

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
    @State private var isUndoing = false
    @State private var lifecycleTask: Task<Void, Never>?
    @State private var pulseTask: Task<Void, Never>?

    private var toastSpec: ToastMotionSpec {
        MotionResolver.resolveToast(reduceMotion: reduceMotion, clock: clock)
    }

    private var bottomClearance: CGFloat {
        bottomClearanceOverride ?? (dynamicTypeSize.isAccessibilitySize ? 68 : 62)
    }

    var body: some View {
        Group {
            if let banner = presentedBanner {
                UndoBannerView(
                    undoBanner: banner,
                    coalescedCount: store.undoToastState?.coalescedCount ?? 1,
                    title: store.l10n.undoBannerTitle(
                        for: banner, volumeUnit: store.babyProfile.volumeUnit, timeZone: store.currentTimeZone),
                    spokenTitle: store.l10n.spokenUndoBannerTitle(
                        for: banner, volumeUnit: store.babyProfile.volumeUnit, timeZone: store.currentTimeZone),
                    l10n: store.l10n,
                    palette: palette,
                    onEdit: { if store.undoBanner == banner { onEdit(banner) } },
                    onUndo: {
                        isUndoing = store.undoBanner == banner
                        Task { await store.performUndo(of: banner) }
                    }
                )
                // One container: without it, VoiceOver's touch areas can stay where the pill was before it rose.
                .accessibilityElement(children: .contain)
                .scaleEffect(
                    isVisible ? (isMorphPulsing ? 1.035 : 1.0) : toastSpec.enterScale,
                    anchor: .bottom
                )
                .offset(y: (isVisible ? 0 : CGFloat(toastSpec.enterOffsetY)) + dragOffsetY)
                .ritamFloatingFade(isVisible: isVisible)
                .simultaneousGesture(dismissDragGesture)
                .padding(.horizontal, NotebookSpacing.screenInset)
                .modifier(HomePillPaperBacking(isOn: showsPaperBacking, isVisible: isVisible, palette: palette))
                .padding(.bottom, bottomClearance - (showsPaperBacking ? NotebookSpacing.sm : 0))
                .modifier(AccessibilityPillRoom(clearance: bottomClearance, isBacked: showsPaperBacking))
            }
        }
        .onAppear {
            if let existing = store.undoBanner {
                presentedBanner = existing
                isVisible = true
            }
        }
        // The whole state, not its id: a started, then discarded timer or a logged, then deleted entry keeps one id.
        .onChange(of: store.undoBanner) { _, next in
            handleBannerChange(next)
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
        // Spec §4: Poništi slips the pill away in 0.22 s; a timeout keeps the calmer exit.
        let exitCurve = isUndoing ? spec.flickExitCurve : spec.exitCurve
        isUndoing = false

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
                guard !Task.isCancelled, store.undoBanner == nextBanner else { return }
                withAnimation(spec.enterCurve.swiftUIAnimation) {
                    isVisible = true
                }
            }
        } else if presentedBanner != nil {
            withAnimation(exitCurve.swiftUIAnimation) {
                isVisible = false
                dragOffsetY = reduceMotion ? 0 : 12
            }
            let exitWaitMs = Int((exitCurve.durationSeconds * 1000).rounded()) + 20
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

/// Calm floating thumb-zone pill naming the exact result (`Pelena · mokra` · `Izmeni` · `Poništi`, `ADR-042`),
/// shown after durable commits, timer starts, edits or deletes. Uses `#available(iOS 26, *)`
/// `.glassEffect(.regular, in: .capsule)` with a Night v3 / Day opaque hairline fallback on iOS 17–25.
/// Text that does not fit beside the buttons moves above them; nothing is truncated.
struct UndoBannerView: View {
    let undoBanner: UndoBannerState
    var coalescedCount: Int = 1
    let title: String
    let spokenTitle: String
    let l10n: L10n
    let palette: NurseryPalette
    let onEdit: () -> Void
    let onUndo: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var showsCoalescedCount: Bool { coalescedCount > 1 && undoBanner.allowsCoalescedCount }

    /// A named result speaks for itself; the glyph stays for general texts and the button-free confirmation.
    private var showsGlyph: Bool { undoBanner.summary == nil || !undoBanner.offersUndo }

    var body: some View {
        toastSurface {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    LargestFittingText { stackedLayout.padding(.vertical, NotebookSpacing.xs) }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: NotebookSpacing.sm) {
                            statusHeader
                            Spacer(minLength: 0)
                            actionButtons.layoutPriority(1)
                        }
                        stackedLayout
                    }
                    .padding(.vertical, NotebookSpacing.xxs)
                    .frame(minHeight: NotebookSpacing.minHitTarget)
                }
            }
            .padding(.horizontal, NotebookSpacing.md)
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

    private var stackedLayout: some View {
        VStack(alignment: .leading, spacing: NotebookSpacing.xxs) {
            statusHeader
            ViewThatFits(in: .horizontal) {
                actionButtons
                VStack(alignment: .leading, spacing: 0) { actionButtonPair }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var statusHeader: some View {
        HStack(spacing: NotebookSpacing.xs) {
            if showsGlyph {
                Image(systemName: undoBanner.glyphName)
                    .font(.subheadline.weight(.semibold))
                    .symbolRenderingMode(.hierarchical)
                    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
                    .foregroundStyle(palette.accent)
                    .contentTransition(reduceMotion ? .opacity : .symbolEffect(.replace.downUp.byLayer))
                    .accessibilityHidden(true)
            }
            Text(title)
                .font(.subheadline.weight(.semibold)).monospacedDigit()
                .accessibilityLabel(spokenTitle)
                .accessibilityIdentifier("undo.pill.title")
                .foregroundStyle(palette.primaryText)
                .multilineTextAlignment(.leading)
                .lineLimit(nil)
                .fixedSize(horizontal: false, vertical: true)
            if showsCoalescedCount {
                Text("×\(coalescedCount)")
                    .calmCaption(weight: .semibold)
                    .monospacedDigit()
                    .foregroundStyle(palette.secondaryText)
                    .contentTransition(reduceMotion ? .identity : .numericText())
                    .motion(.number, value: coalescedCount)
            }
        }
    }

    private var actionButtons: some View {
        // Large text fills its whole target, so the two words need a wider gap against a mis-tap.
        HStack(spacing: dynamicTypeSize.isAccessibilitySize ? NotebookSpacing.lg : NotebookSpacing.xs) {
            actionButtonPair
        }
    }

    @ViewBuilder
    private var actionButtonPair: some View {
        if undoBanner.offersEdit {
            pillButton(l10n.editAction, color: palette.secondaryText, action: onEdit)
        }
        if undoBanner.offersUndo {
            pillButton(l10n.undoBannerActionTitle(for: undoBanner), color: palette.accent, action: onUndo)
        }
    }

    private func pillButton(_ title: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(color)
                .lineLimit(nil).fixedSize(horizontal: false, vertical: true)
                .frame(minWidth: 56, minHeight: NotebookSpacing.minHitTarget)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressableButtonStyle())
    }
}
