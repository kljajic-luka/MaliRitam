import LittleRhythmCore
import SwiftUI

/// Named Build #1 (`ADR-034`, Spec §5) tactile events routed through one settings-gated wrapper.
public enum HapticEvent: Hashable, Sendable {
    case selection
    case tabChange
    case feedSaved
    case diaperSaved
    case sleepStarted
    case sleepStopped
    case undo
    case swipeDetent
    case keepsakeBloom
    case hedgehogPurr
    case padPressIn
    case scrubberDetent
    case destructiveConfirm
    case error

    var sensoryFeedback: SensoryFeedback? {
        switch self {
        case .destructiveConfirm: return .warning
        case .error: return .error
        case .selection, .tabChange, .feedSaved, .diaperSaved, .sleepStarted, .sleepStopped,
            .undo, .swipeDetent, .keepsakeBloom, .hedgehogPurr, .padPressIn, .scrubberDetent:
            return nil
        }
    }

    private var pattern: HapticPatternKind? {
        switch self {
        case .selection, .tabChange: return .selectTick
        case .feedSaved, .diaperSaved, .sleepStopped: return .logCommit
        case .sleepStarted: return .timerLatch
        case .undo: return .undoSoft
        case .swipeDetent: return .swipeDetent
        case .keepsakeBloom: return .keepsakeBloom
        case .hedgehogPurr: return .hedgehogPurr
        case .padPressIn, .scrubberDetent, .destructiveConfirm, .error: return nil
        }
    }

    @MainActor
    func playCoreHaptic(using engine: NurseryHaptics, enabled: Bool, clock: (any Clock)? = nil) {
        guard enabled else { return }
        if let pattern {
            engine.play(pattern, enabled: true, clock: clock)
        } else if self == .padPressIn {
            engine.playPrimaryPadPressIn(enabled: true, clock: clock)
        } else if self == .scrubberDetent {
            engine.playScrubberDetent(enabled: true, clock: clock)
        }
    }
}

private struct HapticsEnabledKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    public var hapticsEnabled: Bool {
        get { self[HapticsEnabledKey.self] }
        set { self[HapticsEnabledKey.self] = newValue }
    }
}

private struct HapticTriggerModifier<Trigger: Equatable>: ViewModifier {
    @Environment(\.hapticsEnabled) private var environmentEnabled
    @Environment(\.motionClock) private var clock
    let event: HapticEvent
    let trigger: Trigger
    let explicitEnabled: Bool?
    private var isEnabled: Bool { explicitEnabled ?? environmentEnabled }

    @ViewBuilder
    func body(content: Content) -> some View {
        let enabled = isEnabled
        let feedback = enabled ? event.sensoryFeedback : nil
        let currentEvent = event
        let currentClock = clock
        content
            .sensoryFeedback(trigger: trigger) { _, _ in feedback }
            .onChange(of: trigger) { _, _ in
                guard enabled else { return }
                currentEvent.playCoreHaptic(using: NurseryHaptics.shared, enabled: true, clock: currentClock)
            }
    }
}

extension View {
    /// Single settings-gated haptic wrapper over `.sensoryFeedback` and `NurseryHaptics`.
    public func haptic<Trigger: Equatable>(_ event: HapticEvent, trigger: Trigger, enabled: Bool? = nil) -> some View {
        modifier(HapticTriggerModifier(event: event, trigger: trigger, explicitEnabled: enabled))
    }

    public func hapticsEnabled(_ enabled: Bool) -> some View { environment(\.hapticsEnabled, enabled) }
}
