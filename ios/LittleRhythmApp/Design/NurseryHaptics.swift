import CoreHaptics
import Foundation
import LittleRhythmCore
#if os(iOS)
import UIKit
#endif

/// Audio-safe CoreHaptics engine (`playsHapticsOnly = true`) rendering all Build #1 Spec §5
/// named envelopes (`HapticPatternCatalog`) with automatic `21:00–07:00` Night Calm clamping.
/// Falls back silently when hardware does not support haptics or `Taktilni odziv` is disabled.
@MainActor
public final class NurseryHaptics {
    public static let shared = NurseryHaptics()

    private let core: HapticEngineCore
    private var lastScrubberDetentAt: Date?

    public init() { self.core = .shared }

    public func configure(clock: any Clock) { core.clock = clock }

    public func prewarm(enabled: Bool) {
        guard enabled else { return }
        core.prewarm()
    }

    /// Plays a named Spec §5 haptic envelope resolved for the current clock (Day vs Night Calm).
    public func play(_ pattern: HapticPatternKind, enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let envelope = HapticPatternCatalog.envelope(for: pattern, nightCalm: isNightCalm(clock: clock))
        let events = envelope.events.map(makeCHHapticEvent(from:))
        guard !events.isEmpty else { return }
        core.play(events: events, curves: [])
    }

    // MARK: - Spec §5 Named Patterns

    public func playSelectTick(enabled: Bool, clock: (any Clock)? = nil) {
        play(.selectTick, enabled: enabled, clock: clock)
    }

    public func playLogCommit(enabled: Bool, clock: (any Clock)? = nil) {
        play(.logCommit, enabled: enabled, clock: clock)
    }

    public func playTimerLatch(enabled: Bool, clock: (any Clock)? = nil) {
        play(.timerLatch, enabled: enabled, clock: clock)
    }

    public func playSwipeDetent(enabled: Bool, clock: (any Clock)? = nil) {
        play(.swipeDetent, enabled: enabled, clock: clock)
    }

    public func playUndoSoft(enabled: Bool, clock: (any Clock)? = nil) {
        play(.undoSoft, enabled: enabled, clock: clock)
    }

    public func playKeepsakeBloom(enabled: Bool, clock: (any Clock)? = nil) {
        play(.keepsakeBloom, enabled: enabled, clock: clock)
    }

    public func playHedgehogPurr(enabled: Bool, clock: (any Clock)? = nil) {
        play(.hedgehogPurr, enabled: enabled, clock: clock)
    }

    // MARK: - Semantic Aliases

    public func playFeedSaved(enabled: Bool, clock: (any Clock)? = nil) {
        play(.logCommit, enabled: enabled, clock: clock)
    }

    public func playDiaperSaved(enabled: Bool, clock: (any Clock)? = nil) {
        play(.logCommit, enabled: enabled, clock: clock)
    }

    public func playSleepStarted(enabled: Bool, clock: (any Clock)? = nil) {
        play(.timerLatch, enabled: enabled, clock: clock)
    }

    public func playSleepStopped(enabled: Bool, clock: (any Clock)? = nil) {
        play(.logCommit, enabled: enabled, clock: clock)
    }

    public func playUndoRewind(enabled: Bool, clock: (any Clock)? = nil) {
        play(.undoSoft, enabled: enabled, clock: clock)
    }

    /// Daytime-only subtle press-in tick reserved for the 3 primary Home bedside pads.
    public func playPrimaryPadPressIn(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled, !isNightCalm(clock: clock) else { return }
        play(.selectTick, enabled: true, clock: clock)
    }

    public func playSoftTick(enabled: Bool, clock: (any Clock)? = nil) {
        play(.selectTick, enabled: enabled, clock: clock)
    }

    /// Frequency-gated (`>= 45 ms`) selection detent for the magnetic backfill scrubber.
    public func playScrubberDetent(enabled: Bool, clock: (any Clock)? = nil, now: Date? = nil) {
        #if os(iOS)
        guard enabled, !UIAccessibility.isVoiceOverRunning else { return }
        #else
        guard enabled else { return }
        #endif
        let timestamp = now ?? (clock ?? core.clock).now
        if let last = lastScrubberDetentAt {
            let delta = timestamp.timeIntervalSince(last)
            if delta >= 0 && delta < 0.045 { return }
        }
        lastScrubberDetentAt = timestamp
        play(.selectTick, enabled: true, clock: clock)
    }

    private func isNightCalm(clock: (any Clock)?) -> Bool { MotionResolver.isNightCalm(clock: clock ?? core.clock) }

    private func makeCHHapticEvent(from spec: HapticEventSpec) -> CHHapticEvent {
        var parameters = [
            CHHapticEventParameter(parameterID: .hapticIntensity, value: Float(spec.intensity)),
            CHHapticEventParameter(parameterID: .hapticSharpness, value: Float(spec.sharpness)),
        ]
        if let attackTime = spec.attackTime {
            parameters.append(CHHapticEventParameter(parameterID: .attackTime, value: Float(attackTime)))
        }
        switch spec.eventType {
        case .transient:
            return CHHapticEvent(
                eventType: .hapticTransient,
                parameters: parameters,
                relativeTime: spec.relativeTimeSeconds
            )
        case .continuous:
            return CHHapticEvent(
                eventType: .hapticContinuous,
                parameters: parameters,
                relativeTime: spec.relativeTimeSeconds,
                duration: spec.durationSeconds
            )
        }
    }
}

@MainActor
private final class HapticEngineCore {
    static let shared = HapticEngineCore()

    var clock: any Clock = SystemClock()
    private var engine: CHHapticEngine?

    func prewarm() {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        _ = prepareEngine()
    }

    func play(events: [CHHapticEvent], curves: [CHHapticParameterCurve]) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        guard let activeEngine = prepareEngine() else { return }

        do {
            let pattern = try CHHapticPattern(events: events, parameterCurves: curves)
            let player = try activeEngine.makePlayer(with: pattern)
            try player.start(atTime: CHHapticTimeImmediate)
        } catch {
            engine = nil
        }
    }

    private func prepareEngine() -> CHHapticEngine? {
        if let engine {
            do {
                try engine.start()
                return engine
            } catch {
                self.engine = nil
            }
        }

        do {
            let created = try CHHapticEngine()
            created.playsHapticsOnly = true
            created.isAutoShutdownEnabled = true
            created.stoppedHandler = { [weak self] _ in
                Task { @MainActor [weak self] in
                    self?.engine = nil
                }
            }
            created.resetHandler = { [weak self] in
                Task { @MainActor [weak self] in
                    self?.engine = nil
                }
            }
            try created.start()
            engine = created
            return created
        } catch {
            return nil
        }
    }
}
