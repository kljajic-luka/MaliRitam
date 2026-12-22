import LittleRhythmCore
import SwiftUI

/// The pinned pads plus the matte tray that unfolds above them (`ADR-042` decision 2, bedside spec §2 and §3).
/// While the tray is open the dock reports its full height, so a visible Undo pill rises above the tray.
struct HomeBedsidePadDock: View {
    let store: AppStore
    let controller: HomeBedsidePadController
    let palette: NurseryPalette
    /// Height of the content above the pads; the stacked AX tray must fit inside it.
    let availableHeight: CGFloat
    let showFeedPadHint: Bool
    let onOpenCapture: (CaptureSheetKind) -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var choiceLineHeight: CGFloat = 22
    @ScaledMetric(relativeTo: .caption) private var captionLineHeight: CGFloat = 16
    @State private var trayHeight: CGFloat = 0
    @State private var commitCheck = HomeBedsideCommitCheck()

    private var motion: HomeBedsideTrayMotion { .resolve(reduceMotion: reduceMotion, clock: store.clock) }

    var body: some View {
        let open = controller.openTray
        HomeQuickCaptureActions(
            hasActiveSleep: store.home.activeSleep != nil, hasActiveFeed: store.home.activeFeed != nil,
            formulaBottleCaption: formulaBottleCaption, openPad: open?.pad, checkedPad: commitCheck.pad,
            showFeedPadHint: showFeedPadHint, l10n: store.l10n, palette: palette,
            onTapPad: {
                commitCheck.cancelPending()
                controller.tap($0, store: store, motion: motion, trayFits: trayFits, openSheet: onOpenCapture)
            },
            onHoldPad: { controller.hold($0, store: store, motion: motion, openSheet: onOpenCapture) },
            onAllOptions: { controller.openAllOptions($0, store: store, motion: motion, openSheet: onOpenCapture) },
            onDismissFeedPadHint: { Task { await store.markFeedPadHintSeen() } }
        )
        .onChange(of: store.undoBanner) { _, banner in commitCheck.follow(banner) }
        .onDisappear { commitCheck.follow(nil) }
        .overlay(alignment: .top) {
            // A zero-height anchor on the pads' top edge: the tray hangs above it, never over the pads.
            Color.clear.frame(height: 0).overlay(alignment: .bottom) {
                if let open {
                    HomeBedsideTrayView(
                        open: open, lastSide: store.lastRecordedSingleBreastSide, store: store, palette: palette,
                        motion: motion, onChoose: { controller.choose($0, store: store, motion: motion) },
                        onClose: { controller.close(motion) }
                    )
                    .id(open.pad)
                    .padding(.horizontal, NotebookSpacing.screenInset).padding(.bottom, NotebookSpacing.xs)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) {
                        $0.size.height
                    } action: {
                        trayHeight = $0
                    }
                    .transition(reduceMotion ? .opacity : .bedsideTrayUnfold(anchor: unfoldAnchor(for: open.pad)))
                }
            }
        }
        .background {
            GeometryReader { proxy in
                Color.clear.preference(
                    key: HomePinnedDockHeightKey.self, value: proxy.size.height + (open == nil ? 0 : trayHeight))
            }
        }
    }

    private var formulaBottleCaption: String? {
        guard case .saveUsualBottle(let volumeMl) = HomeBedsidePadController.action(for: .feed, store: store)
        else { return nil }
        return SerbianFormatter.formatVolume(
            ml: volumeMl, unit: store.babyProfile.volumeUnit, locale: store.preferences.preferredLocale)
    }

    /// The tray unfolds out of the tapped pad; stacked pads unfold from the centre.
    private func unfoldAnchor(for pad: BedsidePad) -> UnitPoint {
        guard !dynamicTypeSize.isAccessibilitySize else { return .bottom }
        switch pad {
        case .feed: return UnitPoint(x: 1.0 / 6.0, y: 1)
        case .diaper: return .bottom
        case .sleep: return UnitPoint(x: 5.0 / 6.0, y: 1)
        }
    }

    /// Below the accessibility sizes the one-row tray always fits. Stacked, it needs every choice row,
    /// the caption and its padding above the pads; otherwise the pad opens its full sheet (spec §3).
    private func trayFits(_ choices: [BedsideTrayChoice]) -> Bool {
        guard dynamicTypeSize.isAccessibilitySize else { return true }
        let rows = choices.reduce(CGFloat(0)) { total, choice in
            let subtitle: CGFloat = if case .bottle = choice { captionLineHeight + 2 } else { 0 }
            let row = max(BedsideDeckMetrics.padMinHeight, choiceLineHeight + subtitle + 2 * NotebookSpacing.sm + 3)
            return total + row
        }
        let showsSideFact = store.lastRecordedSingleBreastSide != nil && choices.contains { $0.isNursing }
        let caption = showsSideFact ? captionLineHeight + NotebookSpacing.xs : 0
        let needed = rows + caption + 3 * NotebookSpacing.xs + CGFloat(choices.count) * NotebookSpacing.xs
        return needed <= availableHeight
    }
}

/// Matte tray of choices (`elevated` surface, never Liquid Glass, FD #22.6). Sides sit as one joined pair;
/// Flašica stands apart with the usual amount. Only a known last side is shown, as a fact; nothing is preselected.
struct HomeBedsideTrayView: View {
    let open: HomeBedsideOpenTray
    let lastSide: BreastSide?
    let store: AppStore
    let palette: NurseryPalette
    let motion: HomeBedsideTrayMotion
    let onChoose: (BedsideTrayChoice) -> Void
    let onClose: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.colorSchemeContrast) private var contrast
    @AccessibilityFocusState private var focusedChoice: BedsideTrayChoice?
    @State private var choicesShown = false

    private var l10n: L10n { store.l10n }

    var body: some View {
        let stacked = dynamicTypeSize.isAccessibilitySize
        let shape = RoundedRectangle(
            cornerRadius: BedsideDeckMetrics.padCornerRadius + NotebookSpacing.xs, style: .continuous)
        VStack(spacing: NotebookSpacing.xs) {
            if open.pad == .feed, let lastSide, let fact = l10n.feedLastSideBadge(lastSide) {
                Text(fact).calmCaption(.caption, weight: .semibold).foregroundStyle(palette.secondaryText)
                    .accessibilityIdentifier("home.tray.feed.lastSide")
            }
            let layout = stacked ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
            layout {
                ForEach(slots, id: \.choice) { slot in
                    if slot.startsGroup, slot.index > 0 {
                        Color.clear.frame(
                            width: stacked ? nil : NotebookSpacing.xs, height: stacked ? NotebookSpacing.xs : nil)
                    }
                    segment(slot, stacked: stacked)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(NotebookSpacing.xs)
        .background(shape.fill(palette.elevatedSurface))
        .overlay(shape.strokeBorder(palette.hairline, lineWidth: contrast == .increased ? 1 : 0.5))
        .accessibilityElement(children: .contain)
        .accessibilityAction(.escape) { onClose() }
        .accessibilityIdentifier("home.tray.\(open.pad.rawValue)")
        .onAppear {
            choicesShown = true
            Task { @MainActor in
                try? await Task.sleep(for: .milliseconds(80))
                focusedChoice = open.choices.first
            }
        }
    }

    private struct Slot {
        let choice: BedsideTrayChoice
        let index, position, groupSize: Int
        var startsGroup: Bool { position == 0 }
    }

    /// Consecutive choices of one kind share a joined surface (Leva | Desna, Mokra | Prljava | Oboje);
    /// every choice gets the same width.
    private var slots: [Slot] {
        let kinds = open.choices.map(Self.kind(of:))
        return open.choices.enumerated().map { index, choice in
            let start = kinds[..<index].lastIndex { $0 != kinds[index] }.map { $0 + 1 } ?? 0
            let end = kinds[index...].firstIndex { $0 != kinds[index] } ?? kinds.count
            return Slot(choice: choice, index: index, position: index - start, groupSize: end - start)
        }
    }

    private func segment(_ slot: Slot, stacked: Bool) -> some View {
        let tokens = palette.padTokens(
            for: open.pad == .diaper ? .diaper : .feed, increasedContrast: contrast == .increased)
        let copy = Self.copy(for: slot.choice, store: store)
        let shape = segmentShape(position: slot.position, of: slot.groupSize, stacked: stacked)
        let delay = motion.choiceDelayBase + motion.choiceDelayStep * Double(slot.index)
        return Button {
            onChoose(slot.choice)
        } label: {
            VStack(spacing: 2) {
                Text(copy.title).titleRounded(.headline, weight: .bold).foregroundStyle(tokens.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let subtitle = copy.subtitle {
                    Text(subtitle).calmCaption(.caption, weight: .semibold).monospacedDigit()
                        .foregroundStyle(tokens.ink)
                }
            }
            .multilineTextAlignment(.center)
            .padding(.horizontal, NotebookSpacing.xs).padding(.vertical, NotebookSpacing.sm)
            .frame(maxWidth: .infinity, minHeight: BedsideDeckMetrics.padMinHeight, maxHeight: .infinity)
            .background(shape.fill(tokens.fill))
            .overlay(shape.strokeBorder(tokens.edge.opacity(contrast == .increased ? 1 : 0.6), lineWidth: 0.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(BedsidePadButtonStyle())
        .opacity(choicesShown ? 1 : 0)
        .animation(motion.unfold?.delay(delay), value: choicesShown)
        .accessibilityLabel(copy.label)
        .accessibilityInputLabels(copy.inputs)
        .accessibilityFocused($focusedChoice, equals: slot.choice)
        .accessibilityIdentifier("home.tray.\(open.pad.rawValue).\(copy.id)")
    }

    private func segmentShape(position: Int, of count: Int, stacked: Bool) -> UnevenRoundedRectangle {
        let radius = BedsideDeckMetrics.padCornerRadius
        let first = position == 0 ? radius : 0
        let last = position == count - 1 ? radius : 0
        return stacked
            ? UnevenRoundedRectangle(
                topLeadingRadius: first, bottomLeadingRadius: last, bottomTrailingRadius: last,
                topTrailingRadius: first, style: .continuous)
            : UnevenRoundedRectangle(
                topLeadingRadius: first, bottomLeadingRadius: first, bottomTrailingRadius: last,
                topTrailingRadius: last, style: .continuous)
    }

    private static func kind(of choice: BedsideTrayChoice) -> Int {
        switch choice {
        case .diaper: 0
        case .nursing: 1
        case .bottle: 2
        }
    }

    private struct ChoiceCopy {
        let id, title: String
        var subtitle: String?
        let label: String
        let inputs: [String]
    }

    private static func copy(for choice: BedsideTrayChoice, store: AppStore) -> ChoiceCopy {
        let l10n = store.l10n
        switch choice {
        case .diaper(let type):
            let title =
                switch type {
                case .wet: l10n.diaperWet
                case .dirty: l10n.diaperDirty
                case .both: l10n.diaperBoth
                }
            return ChoiceCopy(id: type.rawValue, title: title, label: title, inputs: [title])
        case .nursing(let side):
            let (title, long) =
                side == .right
                ? (l10n.sideRight, l10n.feedRightSideButton) : (l10n.sideLeft, l10n.feedLeftSideButton)
            return ChoiceCopy(id: side.rawValue, title: title, label: title, inputs: [title, long])
        case .bottle(let volumeMl):
            let amount = SerbianFormatter.formatVolume(
                ml: volumeMl, unit: store.babyProfile.volumeUnit, locale: store.preferences.preferredLocale)
            return ChoiceCopy(
                id: "bottle", title: l10n.feedMethodBottle, subtitle: amount,
                label: l10n.feedQuickBottleAmount(amount), inputs: [l10n.feedMethodBottle])
        }
    }
}

/// A light scrim over the content above the tray (never over the pads). A touch on it closes the tray,
/// which covers a scroll. After a choice it stays clear for 0.35 s so a sloppy second tap lands nowhere.
struct HomeBedsideTrayScrim: View {
    let controller: HomeBedsidePadController
    let palette: NurseryPalette
    let onClose: () -> Void

    var body: some View {
        if controller.openTray != nil || controller.isShieldActive {
            palette.background.opacity(controller.openTray == nil ? 0 : 0.62)
                .ignoresSafeArea(edges: .top)  // The painted sky reaches under the status bar.
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 0).onChanged { _ in onClose() })
                .accessibilityHidden(true)
                .transition(.opacity)
        }
    }
}

private struct BedsideTrayUnfold: ViewModifier {
    let progress: Double
    let anchor: UnitPoint

    func body(content: Content) -> some View {
        content
            .scaleEffect(x: 0.86 + 0.14 * progress, y: 0.5 + 0.5 * progress, anchor: anchor)
            .offset(y: 12 * (1 - progress))
            .opacity(progress)
    }
}

extension AnyTransition {
    /// Spec §4: the tray unfolds out of the pad from scale (0.86, 0.5) and +12 pt.
    static func bedsideTrayUnfold(anchor: UnitPoint) -> AnyTransition {
        .modifier(
            active: BedsideTrayUnfold(progress: 0, anchor: anchor),
            identity: BedsideTrayUnfold(progress: 1, anchor: anchor))
    }
}
