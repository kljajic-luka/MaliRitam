import LittleRhythmCore
import SwiftUI

extension BedsideTrayChoice {
    var isNursing: Bool {
        if case .nursing = self { return true }
        return false
    }
}

/// The open tray: the pad it belongs to and the exact action it opened with,
/// so a choice saves the value the tray shows (`ADR-042`, bedside spec §2).
struct HomeBedsideOpenTray: Equatable {
    let pad: BedsidePad
    let action: BedsidePadAction

    var choices: [BedsideTrayChoice] {
        if case .openTray(let choices) = action { return choices }
        return []
    }
}

/// Pad taps for the one-tap bedside Home (`FD #30`, `ADR-042`, bedside spec §2, §6 and §9).
///
/// - One tap acts when there is nothing to choose; otherwise it opens the tray. A tap never opens a sheet,
///   except at AX3+ when the stacked tray does not fit above the pads.
/// - `BedsidePadTapGuard` arms when a save returns and when a pad's word changes (also a partner's change);
///   a pad also drops taps while its own write is in flight. Ignored taps do nothing at all.
/// - Holding a pad opens its full sheet; the release that ends the hold never also acts.
/// - After a tray choice, a 0.35 s shield over the content absorbs a sloppy second tap.
@MainActor @Observable
final class HomeBedsidePadController {
    private(set) var openTray: HomeBedsideOpenTray?
    private(set) var isShieldActive = false

    @ObservationIgnored private var tapGuard = BedsidePadTapGuard()
    @ObservationIgnored private var inFlight: Set<BedsidePad> = []
    @ObservationIgnored private var heldPads: Set<BedsidePad> = []
    @ObservationIgnored private var shieldTask: Task<Void, Never>?
    private let origin = ContinuousClock.now

    /// Monotonic time for the guard; never wall-clock time.
    private var now: Duration { origin.duration(to: .now) }

    static func action(for pad: BedsidePad, store: AppStore) -> BedsidePadAction {
        BedsidePadRule.action(
            for: pad,
            timers: BedsideTimerState(
                isSleepRunning: store.home.activeSleep != nil, isNursingRunning: store.home.activeFeed != nil),
            feedingMode: store.babyProfile.feedingMode,
            usualBottleVolumeMl: store.preferences.effectiveDefaultBottleVolumeMl
        )
    }

    static func sheet(for pad: BedsidePad, store: AppStore) -> CaptureSheetKind {
        switch pad {
        case .feed: .feed
        case .diaper: .diaper
        case .sleep: store.home.activeSleep != nil ? .editActiveSleep : .sleep
        }
    }

    /// - Parameter trayFits: false when the stacked AX3+ tray would not fit above the pads.
    func tap(
        _ pad: BedsidePad, store: AppStore, motion: HomeBedsideTrayMotion,
        trayFits: ([BedsideTrayChoice]) -> Bool, openSheet: (CaptureSheetKind) -> Void
    ) {
        if heldPads.remove(pad) != nil { return }
        let tapTime = now
        guard tapGuard.accepts(pad, at: tapTime), !inFlight.contains(pad) else { return }
        if let open = openTray {
            close(motion)
            if open.pad == pad { return }
        }
        let action = Self.action(for: pad, store: store)
        guard case .openTray(let choices) = action else {
            commit(on: pad, store: store) { await HomeBedsidePadController.perform(action, store: store) }
            return
        }
        if pad == .feed { Task { await store.markFeedPadHintSeen() } }
        guard trayFits(choices) else {
            openSheet(Self.sheet(for: pad, store: store))
            return
        }
        tapGuard.recordTrayOpened(on: pad, at: tapTime)
        withAnimation(motion.unfold) { openTray = HomeBedsideOpenTray(pad: pad, action: action) }
    }

    func choose(_ choice: BedsideTrayChoice, store: AppStore, motion: HomeBedsideTrayMotion) {
        guard let open = openTray, open.choices.contains(choice) else { return }
        close(motion)
        raiseShield()
        guard !inFlight.contains(open.pad) else { return }
        commit(on: open.pad, store: store) { await HomeBedsidePadController.perform(choice, store: store) }
    }

    /// A 0.5 s hold: one `selectTick`, then the pad's full sheet.
    func hold(
        _ pad: BedsidePad, store: AppStore, motion: HomeBedsideTrayMotion, openSheet: (CaptureSheetKind) -> Void
    ) {
        heldPads.insert(pad)
        NurseryHaptics.shared.playSelectTick(enabled: store.preferences.hapticsEnabled, clock: store.clock)
        openAllOptions(pad, store: store, motion: motion, openSheet: openSheet)
    }

    /// VoiceOver and Voice Control `Sve opcije`: the same sheet as the hold.
    func openAllOptions(
        _ pad: BedsidePad, store: AppStore, motion: HomeBedsideTrayMotion, openSheet: (CaptureSheetKind) -> Void
    ) {
        close(motion)
        if pad == .feed { Task { await store.markFeedPadHintSeen() } }
        openSheet(Self.sheet(for: pad, store: store))
    }

    func close(_ motion: HomeBedsideTrayMotion) {
        guard openTray != nil else { return }
        withAnimation(motion.fold) { openTray = nil }
    }

    /// A pad changed its word (Spavanje ↔ Završi san, Hranjenje ↔ Završi podoj), from this phone or a partner's.
    func noteWordChange(on pad: BedsidePad) {
        tapGuard.recordCommit(on: pad, at: now)
    }

    /// Closes the tray when its pad no longer means what it showed (a partner's timer, the mode or the amount).
    func closeIfMeaningChanged(store: AppStore, motion: HomeBedsideTrayMotion) {
        guard let open = openTray, Self.action(for: open.pad, store: store) != open.action else { return }
        close(motion)
    }

    /// The capture sheet closed: a hold whose release never reached the pad must not swallow the next tap.
    func sheetDidClose() {
        heldPads.removeAll()
    }

    private func commit(on pad: BedsidePad, store: AppStore, write: @escaping @MainActor () async -> Bool) {
        inFlight.insert(pad)
        Task { @MainActor [weak self] in
            let saved = await write()
            guard let self else { return }
            inFlight.remove(pad)
            if saved {
                let committedAt = now
                tapGuard.recordCommit(on: pad, at: committedAt)
            }
            if pad == .feed { await store.markFeedPadHintSeen() }
        }
    }

    private func raiseShield() {
        shieldTask?.cancel()
        isShieldActive = true
        shieldTask = Task { @MainActor [weak self] in
            try? await Task.sleep(for: BedsidePadTapGuard.trayOpenWindow)
            guard !Task.isCancelled else { return }
            self?.isShieldActive = false
        }
    }

    private static func perform(_ action: BedsidePadAction, store: AppStore) async -> Bool {
        switch action {
        case .startSleep: return await store.startSleep()
        case .stopSleep: return await store.stopSleep()
        case .stopNursing: return await store.stopFeedTimer()
        case .saveUsualBottle(let volumeMl): return await saveBottle(volumeMl, store: store)
        case .openTray: return false
        }
    }

    private static func perform(_ choice: BedsideTrayChoice, store: AppStore) async -> Bool {
        switch choice {
        case .diaper(let type): return await store.logDiaper(offset: .now, details: DiaperDetails(diaperType: type))
        case .nursing(let side): return await store.startFeedTimer(side: side)
        case .bottle(let volumeMl): return await saveBottle(volumeMl, store: store)
        }
    }

    private static func saveBottle(_ volumeMl: Int, store: AppStore) async -> Bool {
        await store.logFeed(offset: .now, details: FeedDetails(method: .bottle, volumeMl: volumeMl))
    }
}

/// Spec §4 tray motion: unfold on `select` (0.22 s Day, 0.26 s Night Calm), fold on the `press` release
/// (0.18 s / 0.22 s), and a 0.16 s crossfade under Reduce Motion.
struct HomeBedsideTrayMotion {
    let unfold: Animation?
    let fold: Animation?
    let choiceDelayBase: Double
    let choiceDelayStep: Double

    static func resolve(reduceMotion: Bool, clock: any Clock) -> HomeBedsideTrayMotion {
        let select = MotionResolver.resolve(.select, reduceMotion: reduceMotion, clock: clock)
        let press = MotionResolver.resolve(.press, reduceMotion: reduceMotion, clock: clock)
        let crossfade = Animation.easeInOut(duration: 0.16)
        return HomeBedsideTrayMotion(
            unfold: reduceMotion ? crossfade : select.animation,
            fold: reduceMotion ? crossfade : press.exitAnimation,
            choiceDelayBase: reduceMotion ? 0 : 0.04,
            choiceDelayStep: reduceMotion ? 0 : 0.028
        )
    }
}

/// When the tray closes and when a pad's word change arms the guard (bedside spec §2 and §9):
/// a sheet opening, the app leaving the foreground, leaving Home, or the open pad changing meaning
/// (a partner's timer, the feeding mode or the usual amount).
struct HomeBedsideTrayLifecycle: ViewModifier {
    let controller: HomeBedsidePadController
    let store: AppStore
    let isCaptureSheetOpen: Bool

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var motion: HomeBedsideTrayMotion { .resolve(reduceMotion: reduceMotion, clock: store.clock) }
    private var padMeanings: [BedsidePadAction] {
        BedsidePad.allCases.map { HomeBedsidePadController.action(for: $0, store: store) }
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: store.home.activeSleep != nil) { _, _ in controller.noteWordChange(on: .sleep) }
            .onChange(of: store.home.activeFeed != nil) { _, _ in controller.noteWordChange(on: .feed) }
            .onChange(of: padMeanings) { _, _ in controller.closeIfMeaningChanged(store: store, motion: motion) }
            .onChange(of: isCaptureSheetOpen) { _, isOpen in
                if isOpen { controller.close(motion) } else { controller.sheetDidClose() }
            }
            .onChange(of: scenePhase) { _, phase in
                if phase != .active { controller.close(motion) }
            }
            // A quick Ritam and back can cancel Home's removal, so `onDisappear` alone is not enough.
            .onChange(of: store.selectedTab) { _, tab in
                if tab != .home { controller.close(motion) }
            }
            .onDisappear { controller.close(motion) }
    }
}
