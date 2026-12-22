import SwiftUI
import UIKit

/// The finger on the day map: a sideways slide, or one tap. A vertical drag stays with the list, because UIKit asks for
/// the direction before the slide begins. SwiftUI's own drag gesture would hold the list still.
struct HistoryMapTouch: UIViewRepresentable {
    /// Where the finger is, where it came down, and whether it still slides.
    let onTouch: (_ point: CGPoint, _ start: CGPoint, _ isSliding: Bool) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let view = UIView()
        let slide = UIPanGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.touched))
        slide.maximumNumberOfTouches = 1
        slide.delegate = context.coordinator
        view.addGestureRecognizer(slide)
        view.addGestureRecognizer(
            UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.touched)))
        return view
    }

    func updateUIView(_ view: UIView, context: Context) { context.coordinator.onTouch = onTouch }

    @MainActor
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var onTouch: ((CGPoint, CGPoint, Bool) -> Void)?

        @objc func touched(_ gesture: UIGestureRecognizer) {
            let point = gesture.location(in: gesture.view)
            let way = (gesture as? UIPanGestureRecognizer)?.translation(in: gesture.view) ?? .zero
            let isSliding = gesture.state == .began || gesture.state == .changed
            onTouch?(point, CGPoint(x: point.x - way.x, y: point.y - way.y), isSliding)
        }

        func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
            // The speed, because the way of a slow finger is often still zero here.
            guard let speed = (gesture as? UIPanGestureRecognizer)?.velocity(in: gesture.view) else { return true }
            return abs(speed.x) > abs(speed.y)
        }

        /// The list starts to scroll only after the slide has said no.
        func gestureRecognizer(
            _ gesture: UIGestureRecognizer, shouldBeRequiredToFailBy other: UIGestureRecognizer
        ) -> Bool {
            gesture is UIPanGestureRecognizer && other is UIPanGestureRecognizer && other.view is UIScrollView
        }
    }
}
