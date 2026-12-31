import SwiftUI
import UIKit

public extension View {
    /// Tells whether the system places the tab bar on the side of the screen, as iPhone Duo does in most positions.
    /// - Parameter action: Called when this view shows up and, from then on, after the place of the bar changes.
    func onVerticalBarChange(perform action: @escaping (Bool) -> Void) -> some View {
        background(VerticalBarObserver(action: action))
    }
}

private struct VerticalBarObserver: UIViewRepresentable {
    let action: (Bool) -> Void

    func makeUIView(context: Context) -> VerticalBarObserverView {
        let view = VerticalBarObserverView()
        view.observe()
        return view
    }

    func updateUIView(_ uiView: VerticalBarObserverView, context: Context) {
        uiView.action = action
    }
}

private final class VerticalBarObserverView: UIView {
    var action: ((Bool) -> Void)?

    private var reported: Bool?

    func observe() {
        guard #available(iOS 27.1, *) else { return }
        registerForTraitChanges(UITraitCollection.systemTraitsAffectingVerticalBarEdge) { (view: Self, _) in
            view.report()
        }
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        report()
    }

    private func report() {
        guard #available(iOS 27.1, *), window != nil else { return }
        // Traits change in the middle of an update, when SwiftUI state cannot.
        Task { @MainActor [weak self] in
            guard let self else { return }
            let isVertical = traitCollection.verticalBarEdge != .unspecified
            guard reported != isVertical else { return }
            reported = isVertical
            action?(isVertical)
        }
    }
}
