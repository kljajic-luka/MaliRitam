import SwiftUI

/// Calm Premium (`ADR-024`, `ADR-034`) Dynamic Type roles: SF Pro Rounded for titles and numbers
/// (`.monospacedDigit()` on numeric roles), New York serif for `Nauka` article body, SF Pro elsewhere.
extension Font {
    public static var titleRounded: Font { titleRounded() }
    public static var heroNumber: Font { heroNumber() }
    public static var number: Font { number() }
    public static var articleBodySerif: Font { .system(.body, design: .serif) }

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
    public func articleBodySerif() -> some View {
        font(.articleBodySerif)
    }
    /// Captions: the compact `dayStyle` by day, never below 13 pt (`.footnote`) at night (Spec §2).
    public func calmCaption(
        _ dayStyle: Font.TextStyle = .caption, design: Font.Design? = nil, weight: Font.Weight? = nil
    ) -> some View {
        modifier(CalmCaptionModifier(dayStyle: dayStyle, design: design, weight: weight))
    }
}

/// Night Calm always forces the dark scheme (`RootView.forcedColorScheme`), so `.dark` covers Night.
private struct CalmCaptionModifier: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let dayStyle: Font.TextStyle
    let design: Font.Design?
    let weight: Font.Weight?

    func body(content: Content) -> some View {
        content.font(.system(colorScheme == .dark ? .footnote : dayStyle, design: design, weight: weight))
    }
}
