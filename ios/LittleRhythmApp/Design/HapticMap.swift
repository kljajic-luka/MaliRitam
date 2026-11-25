import SwiftUI

/// Named ADR-024 tactile events routed through one settings-gated wrapper.
public enum HapticEvent: Hashable, Sendable {
    case selection
    case tabChange
    case feedSaved
    case diaperSaved
    case sleepStarted
    case sleepStopped
    case undo
    case destructiveConfirm
    case error

    var sensoryFeedback: SensoryFeedback? {
        switch self {
        case .selection: return .selection
        case .tabChange: return .impact(weight: .light)
        case .destructiveConfirm: return .warning
        case .error: return .error
        case .feedSaved, .diaperSaved, .sleepStarted, .sleepStopped, .undo: return nil
        }
    }

    @MainActor
    func playCoreHaptic(using engine: NurseryHaptics, enabled: Bool) {
        guard enabled else { return }
        switch self {
        case .feedSaved: engine.playFeedSaved(enabled: true)
        case .diaperSaved: engine.playDiaperSaved(enabled: true)
        case .sleepStarted: engine.playSleepStarted(enabled: true)
        case .sleepStopped: engine.playSleepStopped(enabled: true)
        case .undo: engine.playSoftTick(enabled: true)
        case .selection, .tabChange, .destructiveConfirm, .error: break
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

private enum SharedNurseryHaptics { @MainActor static let shared = NurseryHaptics() }

private struct HapticTriggerModifier<Trigger: Equatable>: ViewModifier {
    @Environment(\.hapticsEnabled) private var environmentEnabled
    let event: HapticEvent
    let trigger: Trigger
    let explicitEnabled: Bool?
    private var isEnabled: Bool { explicitEnabled ?? environmentEnabled }

    @ViewBuilder
    func body(content: Content) -> some View {
        let enabled = isEnabled
        let feedback = enabled ? event.sensoryFeedback : nil
        let currentEvent = event
        content
            .sensoryFeedback(trigger: trigger) { _, _ in feedback }
            .onChange(of: trigger) { _, _ in
                guard enabled else { return }
                currentEvent.playCoreHaptic(using: SharedNurseryHaptics.shared, enabled: true)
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
