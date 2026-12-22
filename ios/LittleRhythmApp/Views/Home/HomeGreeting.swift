import LittleRhythmCore
import SwiftUI

/// The greeting that plays on Home right now, if any (`FD #32` Q9, `ADR-043`). It only draws: no haptic, no write, no
/// layout. When it ends its views are gone, so nothing keeps redrawing.
@MainActor @Observable
final class HomeGreeting {
    struct Playing: Equatable {
        let act: MascotGreeting
        let start: Date
        var hedgehog: Playing? { act.movesHedgehog ? self : nil }
    }

    private(set) var playing: Playing?
    @ObservationIgnored private var end: Task<Void, Never>?

    func play(_ act: MascotGreeting) {
        playing = Playing(act: act, start: .now)
        end?.cancel()
        end = Task { [weak self] in
            try? await Task.sleep(for: .seconds(act.durationSeconds))
            if !Task.isCancelled { self?.stop() }
        }
    }

    func stop() {
        end?.cancel()
        if playing != nil { playing = nil }
    }
}

/// Decides when Home greets. A visit starts when the app opens or comes back; tabs and sheets start none.
struct HomeGreetingLifecycle: ViewModifier {
    let store: AppStore
    let palette: NurseryPalette
    let controller: HomeBedsidePadController
    let isSheetOpen: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityInvertColors) private var invertsColors
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.scenePhase) private var scenePhase
    /// Only the day, like every mascot marker: nothing about the baby, and never in the records or a backup.
    @AppStorage("mascot.lastGreetingDay") private var lastGreetingDay = ""
    @State private var greeting = HomeGreeting()
    @State private var rippledEntry: UUID?
    @MainActor private static var isNewVisit = true

    /// The shore is hidden at the largest text and with inverted colours, so there Home stays still too.
    private var isAllowed: Bool {
        let hasTimer = store.home.activeSleep != nil || store.home.activeFeed != nil
        let conditions = MascotConditions(
            isNightCalm: HomeNightStillness.isStill(resolvedTheme: palette.resolvedTheme, clock: store.clock),
            reduceMotion: reduceMotion, isVisible: scenePhase == .active,
            isLowPower: ProcessInfo.processInfo.isLowPowerModeEnabled,
            suppressContinuous: hasTimer || isSheetOpen || controller.openTray != nil)
        return MascotGreeting.isAllowed(conditions) && HomeOpenHeroMetrics.showsHedgehog(dynamicTypeSize)
            && !invertsColors
    }

    /// The entry just saved, once nothing covers the water: a save from a sheet ripples after the sheet has closed.
    private var savedEntry: UUID? { isAllowed ? store.recentlyCreatedEvent?.id : nil }

    func body(content: Content) -> some View {
        let stopsOnTap = greeting.playing?.act.movesHedgehog == true
        content
            .environment(greeting)
            // Runs beside the buttons, so the tap that ends the greeting also does its own work at once.
            .simultaneousGesture(TapGesture().onEnded { greeting.stop() }, including: stopsOnTap ? .all : .subviews)
            .onChange(of: scenePhase, initial: true) { _, phase in
                if phase == .background { Self.isNewVisit = true }
                if phase == .active { greetNewVisit() }
            }
            .onChange(of: isAllowed) { _, allowed in
                if !allowed { greeting.stop() }
            }
            .onChange(of: savedEntry) { _, entry in
                guard let entry, entry != rippledEntry else { return }
                rippledEntry = entry
                greeting.play(.ripple)
            }
    }

    private func greetNewVisit() {
        guard Self.isNewVisit else { return }
        Self.isNewVisit = false
        guard isAllowed else { return }
        let today = MascotDirector.dayKey(store.clock.now, timeZone: store.clock.timeZone)
        greeting.play(.onOpen(dayKey: today, lastGreetingDayKey: lastGreetingDay))
        lastGreetingDay = today
    }
}

/// The hedgehog's own frames of the greeting, on the same canvas as the still it hands back to.
struct HomeGreetingHedgehog: View {
    let playing: HomeGreeting.Playing
    let size: CGFloat

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { context in
            let frame = playing.act.hedgehogFrame(at: context.date.timeIntervalSince(playing.start))
            Image(decorative: "mascot_clip_wakestretch_day_\(frame < 10 ? "0" : "")\(frame)")
                .resizable().scaledToFit().frame(width: size, height: size)
        }
        .accessibilityIgnoresInvertColors(true).allowsHitTesting(false)
    }
}

/// The falling petal and the one ripple, drawn over the lake of the day painting.
struct HomeShoreGreeting: View {
    @Environment(HomeGreeting.self) private var greeting: HomeGreeting?

    var body: some View {
        let playing = greeting?.playing
        ZStack {
            if let playing, playing.act != .blink {
                TimelineView(.animation(minimumInterval: 1.0 / 60.0)) { context in
                    Canvas { canvas, size in
                        let seconds = context.date.timeIntervalSince(playing.start)
                        if let fall = playing.act.petalFall(at: seconds) { Self.drawPetal(fall, in: canvas, size) }
                        for spread in playing.act.rings(at: seconds) { Self.drawRing(spread, in: canvas, size) }
                    }
                }
                .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .animation(.easeOut(duration: MascotDirector.crossfadeSeconds), value: playing)
    }

    /// Falls from the branch to the spot where the rings start, swaying and turning.
    private static func drawPetal(_ fall: Double, in canvas: GraphicsContext, _ size: CGSize) {
        let eased = fall * fall * (3 - 2 * fall)
        let sway = cos((fall * 2.4 - 0.5) * .pi) * 0.018
        var petal = canvas
        petal.translateBy(x: (0.88 - 0.14 * eased + sway) * size.width, y: (0.48 + 0.237 * eased) * size.height)
        petal.rotate(by: .degrees(-30 + 150 * eased))
        petal.opacity = min(1, fall * 8, (1 - fall) * 12)
        petal.fill(
            Path(ellipseIn: CGRect(x: -6.5, y: -3.6, width: 13, height: 7.2)), with: .color(Color(hex: 0xF2938F)))
        petal.fill(
            Path(ellipseIn: CGRect(x: -4, y: -2.6, width: 6, height: 3)),
            with: .color(Color(hex: 0xFBC4BC, alpha: 0.8)))
    }

    /// Brighter toward the viewer and soft at the edge, so it reads as painted water and not as a drawn line.
    private static func drawRing(_ spread: Double, in canvas: GraphicsContext, _ size: CGSize) {
        let width = 10 + 58 * (1 - (1 - spread) * (1 - spread))
        let oval = CGRect(
            x: 0.74 * size.width - width / 2, y: 0.717 * size.height - width * 0.14, width: width, height: width * 0.28)
        let light = Color(hex: 0xFFF3E6)
        var ring = canvas
        ring.addFilter(.blur(radius: 0.7))
        ring.stroke(
            Path(ellipseIn: oval),
            with: .linearGradient(
                Gradient(colors: [light.opacity(0.22 * (1 - spread)), light.opacity(0.85 * (1 - spread))]),
                startPoint: CGPoint(x: oval.midX, y: oval.minY), endPoint: CGPoint(x: oval.midX, y: oval.maxY)),
            lineWidth: 1.6)
    }
}
