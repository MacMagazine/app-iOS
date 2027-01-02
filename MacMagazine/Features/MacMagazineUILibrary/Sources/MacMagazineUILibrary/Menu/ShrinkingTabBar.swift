import SwiftUI
import UIKit

public extension View {
    /// Shrinks the tab bar below this view while the user scrolls down, keeping every tab in place, and brings it
    /// back when scrolling up. The system can only minimize the bar to its selected tab.
    /// - Parameter expandTrigger: A change to this value also brings the bar back.
    func shrinkingTabBar(isEnabled: Bool, expandTrigger: some Equatable) -> some View {
        background(ShrinkingTabBarBridge(isEnabled: isEnabled, expandTrigger: expandTrigger))
    }
}

/// Turns the movement of a finger into the size of the bar.
struct ScrollDirectionTracker {
    /// Movement in one direction, in points, that counts as scrolling that way instead of an unsteady finger.
    static let threshold: CGFloat = 24

    private(set) var isScrollingDown = false
    private var reference: CGFloat = 0

    mutating func begin() {
        reference = 0
    }

    /// - Parameter translation: Vertical distance from the start of the touch; negative when scrolling down.
    mutating func move(to translation: CGFloat) {
        let distance = translation - reference
        if isScrollingDown ? distance < 0 : distance > 0 {
            reference = translation
        } else if abs(distance) >= Self.threshold {
            isScrollingDown.toggle()
            reference = translation
        }
    }

    mutating func reset() {
        isScrollingDown = false
        reference = 0
    }
}

private struct ShrinkingTabBarBridge<Trigger: Equatable>: UIViewRepresentable {
    let isEnabled: Bool
    let expandTrigger: Trigger

    func makeCoordinator() -> Coordinator {
        Coordinator(expandTrigger: expandTrigger)
    }

    func makeUIView(context: Context) -> ShrinkingTabBarView {
        ShrinkingTabBarView()
    }

    func updateUIView(_ uiView: ShrinkingTabBarView, context: Context) {
        uiView.isEnabled = isEnabled
        if context.coordinator.expandTrigger != expandTrigger {
            context.coordinator.expandTrigger = expandTrigger
            uiView.expand()
        }
    }

    final class Coordinator {
        var expandTrigger: Trigger

        init(expandTrigger: Trigger) {
            self.expandTrigger = expandTrigger
        }
    }
}

private final class ShrinkingTabBarView: UIView, UIGestureRecognizerDelegate {
    /// Small enough to show more of the content, with buttons that are still easy to hit.
    private static let compactScale: CGFloat = 0.8
    private static let animationKey = "shrinkingTabBar"

    var isEnabled = false {
        didSet {
            guard isEnabled != oldValue else { return }
            if isEnabled {
                install()
            } else {
                expand()
            }
        }
    }

    private weak var tabBar: UITabBar?
    private var installTask: Task<Void, Never>?
    private var laidOutSize = CGSize.zero
    private var tracker = ScrollDirectionTracker()
    private var touchedScrollViews: [UIScrollView] = []
    private lazy var panGesture: UIPanGestureRecognizer = {
        let gesture = UIPanGestureRecognizer(target: self, action: #selector(panned))
        gesture.cancelsTouchesInView = false
        gesture.delegate = self
        return gesture
    }()

    override func didMoveToWindow() {
        super.didMoveToWindow()
        guard window != nil else {
            installTask?.cancel()
            panGesture.view?.removeGestureRecognizer(panGesture)
            tabBar = nil
            return
        }
        install()
    }

    /// The system lays the bar out again when the screen rotates, which must not find it scaled.
    override func layoutSubviews() {
        super.layoutSubviews()
        guard laidOutSize != bounds.size else { return }
        laidOutSize = bounds.size
        tracker.reset()
        tabBar?.layer.removeAnimation(forKey: Self.animationKey)
        tabBar?.layer.sublayerTransform = CATransform3DIdentity
    }

    func expand() {
        tracker.reset()
        applySize()
    }

    private func install() {
        guard isEnabled, tabBar == nil, window != nil else { return }
        installTask?.cancel()
        installTask = Task { @MainActor [weak self] in
            // The tab bar is created by SwiftUI after this view, so wait for it to show up.
            for _ in 0..<50 {
                guard let self, !Task.isCancelled else { return }
                if let found = closestTabBar() {
                    tabBar = found
                    // The superview of the bar floats above the content and does not see its touches.
                    tabBarController(of: found)?.view.addGestureRecognizer(panGesture)
                    return
                }
                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }

    @objc
    private func panned(_ gesture: UIPanGestureRecognizer) {
        guard isEnabled else { return }
        switch gesture.state {
        case .began:
            tracker.begin()
            touchedScrollViews = scrollViews(under: gesture)
        case .changed:
            // Dragging a slider or a row to reorder moves the finger, not the screen.
            guard touchedScrollViews.contains(where: \.isDragging) else { return }
            tracker.move(to: gesture.translation(in: gesture.view).y)
        default:
            touchedScrollViews = []
            return
        }
        applySize()
    }

    /// Scales what is inside the bar, not the bar: the system sets its frame again whenever the text size or the
    /// tabs change, and a frame set on a scaled view gives it the wrong size.
    private func applySize() {
        guard let layer = tabBar?.layer else { return }
        let scale = tracker.isScrollingDown ? Self.compactScale : 1
        guard layer.sublayerTransform.m11 != scale else { return }
        let animation = CASpringAnimation(perceptualDuration: 0.35, bounce: 0.15)
        animation.keyPath = #keyPath(CALayer.sublayerTransform)
        animation.fromValue = (layer.presentation() ?? layer).sublayerTransform
        animation.duration = animation.settlingDuration
        layer.sublayerTransform = CATransform3DMakeScale(scale, scale, 1)
        layer.add(animation, forKey: Self.animationKey)
    }

    private func scrollViews(under gesture: UIGestureRecognizer) -> [UIScrollView] {
        var touched = gesture.view?.hitTest(gesture.location(in: gesture.view), with: nil)
        var found: [UIScrollView] = []
        while let current = touched {
            if let scrollView = current as? UIScrollView {
                found.append(scrollView)
            }
            touched = current.superview
        }
        return found
    }

    private func tabBarController(of tabBar: UITabBar) -> UITabBarController? {
        var responder: UIResponder? = tabBar
        while let current = responder {
            if let controller = current as? UITabBarController {
                return controller
            }
            responder = current.next
        }
        return nil
    }

    private func closestTabBar() -> UITabBar? {
        var ancestor = superview
        while let current = ancestor {
            if let match = current.firstDescendant(ofType: UITabBar.self) {
                return match
            }
            ancestor = current.superview
        }
        return nil
    }

    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}
