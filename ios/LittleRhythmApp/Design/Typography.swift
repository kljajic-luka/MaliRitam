import SwiftUI

/// Calm Premium (ADR-024) Dynamic Type roles: SF Pro Rounded for titles and numbers only
/// (`.monospacedDigit()` on numeric roles); body stays default SF Pro.
extension Font {
    public static var titleRounded: Font { titleRounded() }
    public static var heroNumber: Font { heroNumber() }
    public static var number: Font { number() }

    public static func titleRounded(_ style: Font.TextStyle = .title2, weight: Font.Weight = .semibold) -> Font {
        .system(style, design: .rounded, weight: weight)
    }

    public static func heroNumber(_ style: Font.TextStyle = .largeTitle, weight: Font.Weight = .bold) -> Font {
        .system(style, design: .rounded, weight: weight).monospacedDigit()
    }

    public static func number(_ style: Font.TextStyle = .body, weight: Font.Weight = .semibold) -> Font {
        .system(style, design: .rounded, weight: weight).monospacedDigit()
    }
}

extension View {
    public func titleRounded(_ style: Font.TextStyle = .title2, weight: Font.Weight = .semibold) -> some View {
        font(.titleRounded(style, weight: weight))
    }
    public func heroNumber(_ style: Font.TextStyle = .largeTitle, weight: Font.Weight = .bold) -> some View {
        font(.heroNumber(style, weight: weight)).monospacedDigit()
    }
    public func number(_ style: Font.TextStyle = .body, weight: Font.Weight = .semibold) -> some View {
        font(.number(style, weight: weight)).monospacedDigit()
    }
}
