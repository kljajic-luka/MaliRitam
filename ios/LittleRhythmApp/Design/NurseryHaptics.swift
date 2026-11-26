import CoreHaptics
import Foundation
import LittleRhythmCore
#if os(iOS)
import UIKit
#endif

/// Audio-safe CoreHaptics engine implementing ADR-025 sculpted bedside envelopes
/// with automatic 21:00–07:00 Night Calm resonance clamping.
/// Falls back silently when hardware does not support haptics or haptics are disabled.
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

    /// Warm Cushioned Lock: 55 ms continuous swell + 60 ms lock transient (5 ms clearance).
    public func playFeedSaved(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let night = isNightCalm(clock: clock)
        let events = [
            continuousEvent(
                time: 0.000,
                duration: 0.055,
                intensity: dampedIntensity(0.38, scale: 0.62, night: night),
                sharpness: clampedSharpness(0.18, maxNight: 0.22, night: night)
            ),
            transientEvent(
                time: 0.060,
                intensity: dampedIntensity(0.64, scale: 0.62, night: night),
                sharpness: clampedSharpness(0.28, maxNight: 0.22, night: night)
            ),
        ]
        let curves = [
            parameterCurve(
                .hapticIntensityControl,
                relativeTime: 0.000,
                points: [(0.000, 0.35), (0.030, 1.00), (0.055, 0.20), (0.059, 1.00)]
            )
        ]
        core.play(events: events, curves: curves)
    }

    /// Cat-Paw Twin Detent: paired soft transients with wider overnight spacing.
    public func playDiaperSaved(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let night = isNightCalm(clock: clock)
        let events = [
            transientEvent(
                time: 0.000,
                intensity: dampedIntensity(0.46, scale: 0.60, night: night),
                sharpness: clampedSharpness(0.32, maxNight: 0.25, night: night)
            ),
            transientEvent(
                time: night ? 0.078 : 0.072,
                intensity: dampedIntensity(0.62, scale: 0.60, night: night),
                sharpness: clampedSharpness(0.45, maxNight: 0.25, night: night)
            ),
        ]
        core.play(events: events, curves: [])
    }

    /// Exhale Settle: 135 ms continuous envelope tapering down in intensity and sharpness.
    public func playSleepStarted(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let night = isNightCalm(clock: clock)
        let events = [
            continuousEvent(
                time: 0.000,
                duration: 0.135,
                intensity: dampedIntensity(0.44, scale: 0.58, night: night),
                sharpness: clampedSharpness(0.24, maxNight: 0.20, night: night)
            )
        ]
        let curves = [
            parameterCurve(
                .hapticIntensityControl,
                relativeTime: 0.000,
                points: [(0.000, 0.95), (0.060, 0.60), (0.135, 0.00)]
            ),
            parameterCurve(
                .hapticSharpnessControl,
                relativeTime: 0.000,
                points: [(0.000, 0.00), (0.135, -0.16)]
            ),
        ]
        core.play(events: events, curves: curves)
    }

    /// Gentle Wake Lift: 70 ms rising continuous swell + 76 ms release transient (6 ms clearance).
    public func playSleepStopped(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let night = isNightCalm(clock: clock)
        let events = [
            continuousEvent(
                time: 0.000,
                duration: 0.070,
                intensity: dampedIntensity(0.36, scale: 0.62, night: night),
                sharpness: clampedSharpness(0.20, maxNight: 0.20, night: night)
            ),
            transientEvent(
                time: 0.076,
                intensity: dampedIntensity(0.58, scale: 0.62, night: night),
                sharpness: clampedSharpness(0.42, maxNight: 0.26, night: night)
            ),
        ]
        let curves = [
            parameterCurve(
                .hapticIntensityControl,
                relativeTime: 0.000,
                points: [(0.000, 0.30), (0.070, 1.00)]
            ),
            parameterCurve(
                .hapticSharpnessControl,
                relativeTime: 0.000,
                points: [(0.000, 0.00), (0.070, night ? 0.06 : 0.18), (0.075, 0.00)]
            ),
        ]
        core.play(events: events, curves: curves)
    }

    /// Reverse Pull-Back: catch transient followed by 88 ms downward pitch-decay continuous tail.
    public func playUndoRewind(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let night = isNightCalm(clock: clock)
        let events = [
            transientEvent(
                time: 0.000,
                intensity: dampedIntensity(0.52, scale: 0.62, night: night),
                sharpness: clampedSharpness(0.46, maxNight: 0.28, night: night)
            ),
            continuousEvent(
                time: 0.024,
                duration: 0.088,
                intensity: dampedIntensity(0.42, scale: 0.62, night: night),
                sharpness: clampedSharpness(0.34, maxNight: 0.28, night: night)
            ),
        ]
        let curves = [
            parameterCurve(
                .hapticIntensityControl,
                relativeTime: 0.024,
                points: [(0.000, 1.00), (0.088, 0.10)]
            ),
            parameterCurve(
                .hapticSharpnessControl,
                relativeTime: 0.024,
                points: [(0.000, 0.00), (0.088, night ? -0.16 : -0.24)]
            ),
        ]
        core.play(events: events, curves: curves)
    }

    /// Daytime-only subtle press-in tick reserved exclusively for the 3 primary Home bedside pads.
    public func playPrimaryPadPressIn(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled, !isNightCalm(clock: clock) else { return }
        let events = [transientEvent(time: 0.000, intensity: 0.26, sharpness: 0.18)]
        core.play(events: events, curves: [])
    }

    /// Soft utility confirmation tick with overnight resonance clamping.
    public func playSoftTick(enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        let night = isNightCalm(clock: clock)
        let events = [
            transientEvent(
                time: 0.000,
                intensity: dampedIntensity(0.30, scale: 0.60, night: night),
                sharpness: clampedSharpness(0.32, maxNight: 0.24, night: night)
            )
        ]
        core.play(events: events, curves: [])
    }

    /// Frequency-gated (>= 45 ms) whisper detent for the magnetic backfill scrubber.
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
        let night = isNightCalm(clock: clock)
        let event = transientEvent(time: 0.000, intensity: night ? 0.14 : 0.20, sharpness: night ? 0.16 : 0.24)
        core.play(events: [event], curves: [])
    }

    private func isNightCalm(clock: (any Clock)?) -> Bool { MotionResolver.isNightCalm(clock: clock ?? core.clock) }

    private func dampedIntensity(_ value: Float, scale: Float, night: Bool) -> Float {
        night ? max(0.24, value * scale) : value
    }

    private func clampedSharpness(_ value: Float, maxNight: Float, night: Bool) -> Float {
        night ? min(value, maxNight) : value
    }

    private func transientEvent(time: TimeInterval, intensity: Float, sharpness: Float) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticTransient,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time
        )
    }

    private func continuousEvent(
        time: TimeInterval,
        duration: TimeInterval,
        intensity: Float,
        sharpness: Float
    ) -> CHHapticEvent {
        CHHapticEvent(
            eventType: .hapticContinuous,
            parameters: [
                CHHapticEventParameter(parameterID: .hapticIntensity, value: intensity),
                CHHapticEventParameter(parameterID: .hapticSharpness, value: sharpness),
            ],
            relativeTime: time,
            duration: duration
        )
    }

    private func parameterCurve(
        _ id: CHHapticDynamicParameter.ID,
        relativeTime: TimeInterval,
        points: [(TimeInterval, Float)]
    ) -> CHHapticParameterCurve {
        CHHapticParameterCurve(
            parameterID: id,
            controlPoints: points.map { CHHapticParameterCurve.ControlPoint(relativeTime: $0.0, value: $0.1) },
            relativeTime: relativeTime
        )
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
