import SwiftUI
import UIKit

/// Touches on the ring (`FL-R1`). A swipe up or down that starts here scrolls the page, as it does everywhere else.
/// A tap, a slide that starts sideways, or a short hold and then a slide in any direction reads the ring.
/// UIKit, because a SwiftUI drag cannot step aside for the scroll view once it sees which way the finger goes.
struct RhythmRingTouchSurface: UIViewRepresentable {
    let isOnRing: (CGPoint) -> Bool
    let onTap: (CGPoint) -> Void
    /// Where the thumb is while it slides, and `nil` once it lets go.
    let onSlide: (CGPoint?) -> Void

    func makeUIView(context: Context) -> TouchView { TouchView() }

    func updateUIView(_ view: TouchView, context: Context) { view.surface = self }

    final class TouchView: UIView {
        var surface: RhythmRingTouchSurface?

        init() {
            super.init(frame: .zero)
            let hold = UILongPressGestureRecognizer(target: self, action: #selector(slide))
            hold.minimumPressDuration = 0.2
            let recognizers = [
                UITapGestureRecognizer(target: self, action: #selector(tap)), hold,
                UIPanGestureRecognizer(target: self, action: #selector(slide)),
            ]
            for recognizer in recognizers { addGestureRecognizer(recognizer) }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { nil }

        override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { surface?.isOnRing(point) ?? false }

        /// UIKit asks this about the page's own scrolling too, and that must always get its yes.
        override func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard recognizer.view === self, let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let velocity = pan.velocity(in: self)
            return abs(velocity.x) > abs(velocity.y)
        }

        @objc private func tap(_ recognizer: UITapGestureRecognizer) { surface?.onTap(recognizer.location(in: self)) }

        @objc private func slide(_ recognizer: UIGestureRecognizer) {
            let isSliding = recognizer.state == .began || recognizer.state == .changed
            surface?.onSlide(isSliding ? recognizer.location(in: self) : nil)
        }
    }
}
