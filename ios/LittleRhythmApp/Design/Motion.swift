import LittleRhythmCore
import SwiftUI

private struct MotionClockKey: EnvironmentKey { static let defaultValue: any Clock = SystemClock() }

extension EnvironmentValues {
    public var motionClock: any Clock {
        get { self[MotionClockKey.self] }
        set { self[MotionClockKey.self] = newValue }
    }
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

extension ResolvedMotion { public var animation: Animation? { curve.swiftUIAnimation } }

private struct CalmMotionModifier<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.motionClock) private var clock
    let token: MotionToken
    let value: Value
    func body(content: Content) -> some View {
        let animation = MotionResolver.resolve(token, reduceMotion: reduceMotion, clock: clock).animation
        content.animation(animation, value: value)
    }
}

extension View {
    public func motion<Value: Equatable>(_ token: MotionToken, value: Value) -> some View {
        modifier(CalmMotionModifier(token: token, value: value))
    }

    public func motionClock(_ clock: any Clock) -> some View { environment(\.motionClock, clock) }
}
