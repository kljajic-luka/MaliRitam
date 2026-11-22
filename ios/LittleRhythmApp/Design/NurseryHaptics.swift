import CoreHaptics
import Foundation

/// Gentle CoreHaptics tactile signatures for 3 A.M. one-handed confirmations.
/// Falls back silently when hardware does not support haptics or haptics are disabled.
@MainActor
public final class NurseryHaptics {
    private var engine: CHHapticEngine?

    public init() {}

    public func playFeedSaved(enabled: Bool) {
        guard enabled else { return }
        playEvents([
            (time: 0.0, intensity: 0.48, sharpness: 0.25, duration: 0.055),
            (time: 0.11, intensity: 0.62, sharpness: 0.30, duration: 0.075)
        ])
    }

    public func playDiaperSaved(enabled: Bool) {
        guard enabled else { return }
        playEvents([
            (time: 0.0, intensity: 0.50, sharpness: 0.42, duration: 0.045)
        ])
    }

    public func playSleepStarted(enabled: Bool) {
        guard enabled else { return }
        playEvents([
            (time: 0.0, intensity: 0.45, sharpness: 0.22, duration: 0.09),
            (time: 0.14, intensity: 0.28, sharpness: 0.15, duration: 0.12)
        ])
    }

    public func playSleepStopped(enabled: Bool) {
        guard enabled else { return }
        playEvents([
            (time: 0.0, intensity: 0.36, sharpness: 0.28, duration: 0.06),
            (time: 0.10, intensity: 0.58, sharpness: 0.38, duration: 0.08)
        ])
    }

    public func playSoftTick(enabled: Bool) {
        guard enabled else { return }
        playEvents([
            (time: 0.0, intensity: 0.30, sharpness: 0.32, duration: 0.03)
        ])
    }

    private func playEvents(
        _ specs: [(time: TimeInterval, intensity: Float, sharpness: Float, duration: TimeInterval)]
    ) {
        guard CHHapticEngine.capabilitiesForHardware().supportsHaptics else { return }
        guard let activeEngine = prepareEngine() else { return }

        let events = specs.map { spec in
            CHHapticEvent(
                eventType: .hapticTransient,
                parameters: [
                    CHHapticEventParameter(parameterID: .hapticIntensity, value: spec.intensity),
                    CHHapticEventParameter(parameterID: .hapticSharpness, value: spec.sharpness)
                ],
                relativeTime: spec.time,
                duration: spec.duration
            )
        }

        do {
            let pattern = try CHHapticPattern(events: events, parameters: [])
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
