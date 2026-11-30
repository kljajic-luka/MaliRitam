import Foundation

/// Named Build #1 haptic patterns (`ADR-034`, Spec §5).
public enum HapticPatternKind: String, CaseIterable, Hashable, Sendable {
    case selectTick, logCommit, timerLatch, swipeDetent, undoSoft, keepsakeBloom, hedgehogPurr
}

/// Platform-neutral haptic event kind mirroring CoreHaptics transient and continuous events.
public enum HapticEventType: String, Equatable, Sendable { case transient, continuous }

/// Pure parameter specification for a single haptic event inside a named pattern envelope.
public struct HapticEventSpec: Equatable, Sendable {
    public let eventType: HapticEventType
    public let relativeTimeSeconds, durationSeconds, intensity, sharpness: Double
    public let attackTime: Double?

    public init(
        eventType: HapticEventType, relativeTimeSeconds: Double, durationSeconds: Double = 0,
        intensity: Double, sharpness: Double, attackTime: Double? = nil
    ) {
        self.eventType = eventType
        self.relativeTimeSeconds = relativeTimeSeconds
        self.durationSeconds = durationSeconds
        self.intensity = intensity
        self.sharpness = sharpness
        self.attackTime = attackTime
    }

    public static func transient(at time: Double = 0, intensity: Double, sharpness: Double) -> HapticEventSpec {
        HapticEventSpec(eventType: .transient, relativeTimeSeconds: time, intensity: intensity, sharpness: sharpness)
    }

    public static func continuous(
        at time: Double = 0, durationSeconds: Double, intensity: Double, sharpness: Double, attackTime: Double? = nil
    ) -> HapticEventSpec {
        HapticEventSpec(
            eventType: .continuous, relativeTimeSeconds: time, durationSeconds: durationSeconds,
            intensity: intensity, sharpness: sharpness, attackTime: attackTime
        )
    }
}

/// Complete resolved envelope for a named haptic pattern in Day or Night Calm mode.
public struct HapticEnvelope: Equatable, Sendable {
    public let pattern: HapticPatternKind
    public let isNightCalm: Bool
    public let events: [HapticEventSpec]
    /// Gesture progress threshold (`0.25` for `swipeDetent`, `nil` otherwise).
    public let triggerDragProgress: Double?

    public var totalDurationSeconds: Double {
        events.map { $0.relativeTimeSeconds + $0.durationSeconds }.max() ?? 0
    }
    public var maxIntensity: Double { events.map(\.intensity).max() ?? 0 }
    public var maxSharpness: Double { events.map(\.sharpness).max() ?? 0 }
}

private struct HapticEnvelopePair: Sendable {
    let day, night: [HapticEventSpec]
    var triggerDragProgress: Double?
}

/// Pure `ADR-034` Spec §5 haptic envelope catalog shared across Linux unit tests and iOS `NurseryHaptics`.
public enum HapticPatternCatalog {
    public static let maxNightCalmSharpness: Double = 0.28
    public static let maxEnvelopeDurationSeconds: Double = 0.14
    public static let swipeDetentProgressThreshold: Double = 0.25

    private static let table: [HapticPatternKind: HapticEnvelopePair] = [
        .selectTick: HapticEnvelopePair(
            day: [.transient(intensity: 0.35, sharpness: 0.35)],
            night: [.transient(intensity: 0.21, sharpness: 0.20)]
        ),
        .logCommit: HapticEnvelopePair(
            day: [
                .transient(at: 0.0, intensity: 0.50, sharpness: 0.30),
                .transient(at: 0.075, intensity: 0.32, sharpness: 0.22),
            ],
            night: [
                .transient(at: 0.0, intensity: 0.30, sharpness: 0.20),
                .transient(at: 0.075, intensity: 0.19, sharpness: 0.18),
            ]
        ),
        .timerLatch: HapticEnvelopePair(
            day: [
                .continuous(at: 0.0, durationSeconds: 0.045, intensity: 0.25, sharpness: 0.20, attackTime: 0.2),
                .transient(at: 0.045, intensity: 0.55, sharpness: 0.45),
            ],
            night: [
                .continuous(at: 0.0, durationSeconds: 0.045, intensity: 0.15, sharpness: 0.15, attackTime: 0.2),
                .transient(at: 0.045, intensity: 0.33, sharpness: 0.25),
            ]
        ),
        .swipeDetent: HapticEnvelopePair(
            day: [.transient(intensity: 0.55, sharpness: 0.60)],
            night: [.transient(intensity: 0.30, sharpness: 0.28)],
            triggerDragProgress: swipeDetentProgressThreshold
        ),
        .undoSoft: HapticEnvelopePair(
            day: [
                .transient(at: 0.0, intensity: 0.40, sharpness: 0.28),
                .transient(at: 0.060, intensity: 0.22, sharpness: 0.18),
            ],
            night: [
                .transient(at: 0.0, intensity: 0.24, sharpness: 0.20),
                .transient(at: 0.060, intensity: 0.13, sharpness: 0.15),
            ]
        ),
        .keepsakeBloom: HapticEnvelopePair(
            day: [
                .continuous(at: 0.0, durationSeconds: 0.120, intensity: 0.38, sharpness: 0.18),
                .transient(at: 0.090, intensity: 0.42, sharpness: 0.25),
            ],
            night: [
                .continuous(at: 0.0, durationSeconds: 0.120, intensity: 0.23, sharpness: 0.15),
                .transient(at: 0.090, intensity: 0.25, sharpness: 0.18),
            ]
        ),
        .hedgehogPurr: HapticEnvelopePair(
            day: [.transient(intensity: 0.25, sharpness: 0.18)],
            night: [.transient(intensity: 0.15, sharpness: 0.15)]
        ),
    ]

    public static func envelope(for pattern: HapticPatternKind, nightCalm: Bool) -> HapticEnvelope {
        let pair = table[pattern]
        return HapticEnvelope(
            pattern: pattern, isNightCalm: nightCalm,
            events: nightCalm ? (pair?.night ?? []) : (pair?.day ?? []),
            triggerDragProgress: pair?.triggerDragProgress
        )
    }

    public static func envelope(for pattern: HapticPatternKind, hour: Int) -> HapticEnvelope {
        envelope(for: pattern, nightCalm: MotionResolver.isNightCalm(hour: hour))
    }

    public static func envelope(for pattern: HapticPatternKind, clock: any Clock) -> HapticEnvelope {
        envelope(for: pattern, nightCalm: MotionResolver.isNightCalm(clock: clock))
    }

    /// Returns true once when a drag gesture crosses the 25% `swipeDetent` threshold.
    public static func shouldFireSwipeDetent(previousProgress: Double, currentProgress: Double) -> Bool {
        previousProgress < swipeDetentProgressThreshold && currentProgress >= swipeDetentProgressThreshold
    }
}
