import LittleRhythmCore
import SwiftUI

private struct MotionClockKey: EnvironmentKey { static let defaultValue: any Clock = SystemClock() }

extension EnvironmentValues {
    public var motionClock: any Clock {
        get { self[MotionClockKey.self] }
        set { self[MotionClockKey.self] = newValue }
    }
}

private struct HomeStillNightKey: EnvironmentKey { static let defaultValue = false }

extension EnvironmentValues {
    /// Home stands still at night (`FD #32` Q18, `HomeNightStillness`). Set by Home for itself and its pill only.
    public var homeStillNight: Bool {
        get { self[HomeStillNightKey.self] }
        set { self[HomeStillNightKey.self] = newValue }
    }

    /// Reduce Motion or the still night Home: both take the same paths, a fade or a change of shade and no movement.
    public var prefersStillness: Bool { accessibilityReduceMotion || homeStillNight }
}

extension ResolvedMotionCurve {
    public var swiftUIAnimation: Animation? {
        switch self {
        case .spring(let duration, let bounce): return .spring(duration: duration, bounce: bounce)
        case .easeInOut(let duration): return .easeInOut(duration: duration)
        case .easeOut(let duration): return .easeOut(duration: duration)
        case .crossfade(let duration): return .easeInOut(duration: duration)
        case .none: return nil
        }
    }
}

extension ResolvedMotion {
    public var animation: Animation? { curve.swiftUIAnimation }
    public var exitAnimation: Animation? { exitCurve?.swiftUIAnimation }
    public var tabPillAnimation: Animation? { tabPillCurve?.swiftUIAnimation }

    /// Resolves touch-down (`100/120 ms` easeOut) vs release (`180/220 ms` bounce 0; `140 ms` easeOut under RM).
    public func pressAnimation(isPressed: Bool) -> Animation? {
        isPressed ? animation : (exitAnimation ?? animation)
    }
}

private struct CalmMotionModifier<Value: Equatable>: ViewModifier {
    @Environment(\.prefersStillness) private var reduceMotion
    @Environment(\.motionClock) private var clock
    let token: MotionToken
    let value: Value
    let includeEntryDelay: Bool
    func body(content: Content) -> some View {
        let resolved = MotionResolver.resolve(token, reduceMotion: reduceMotion, clock: clock)
        let animation = resolved.animation.map {
            includeEntryDelay && resolved.entryDelaySeconds > 0 ? $0.delay(resolved.entryDelaySeconds) : $0
        }
        content.animation(animation, value: value)
    }
}

extension View {
    public func motion<Value: Equatable>(
        _ token: MotionToken,
        value: Value,
        includeEntryDelay: Bool = true
    ) -> some View {
        modifier(CalmMotionModifier(token: token, value: value, includeEntryDelay: includeEntryDelay))
    }

    public func tactilePressEffect(isPressed: Bool, resolved: ResolvedMotion) -> some View {
        scaleEffect(isPressed ? resolved.scaleOnPress : 1.0)
            .opacity(isPressed ? resolved.opacityOnPress : 1.0)
            .animation(resolved.pressAnimation(isPressed: isPressed), value: isPressed)
    }

    public func motionClock(_ clock: any Clock) -> some View { environment(\.motionClock, clock) }

    /// Marks Home, or its pill while Home shows, as standing still when it is night there (`HomeNightStillness`).
    func stillAtNight(palette: NurseryPalette, clock: any Clock, onHome: Bool = true) -> some View {
        environment(
            \.homeStillNight,
            onHome && HomeNightStillness.isStill(resolvedTheme: palette.resolvedTheme, clock: clock))
    }
}
