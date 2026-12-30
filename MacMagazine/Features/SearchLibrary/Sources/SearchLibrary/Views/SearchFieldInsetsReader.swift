import SwiftUI
import UIKit

/// Horizontal distance between the edges of the search content and the system search field.
struct SearchFieldInsets: Equatable {
    var leading: CGFloat = 16
    var trailing: CGFloat = 16
}

/// Measures where the system search field sits relative to the safe area of its screen.
///
/// The field is positioned by UIKit (layout margins differ by device and the
/// toolbar can be wider than the content), so fixed SwiftUI padding cannot
/// line up with its edges. Nothing is reported while the field is collapsed
/// or absent, which keeps the default insets.
struct SearchFieldInsetsReader: UIViewRepresentable {
    let onChange: (SearchFieldInsets) -> Void

    func makeUIView(context: Context) -> InsetsView {
        InsetsView()
    }

    func updateUIView(_ view: InsetsView, context: Context) {
        view.onChange = onChange
    }

    final class InsetsView: UIView {
        var onChange: ((SearchFieldInsets) -> Void)?
        private var lastReported: SearchFieldInsets?
        private var pollTask: Task<Void, Never>?

        override func layoutSubviews() {
            super.layoutSubviews()
            report()
        }

        override func didMoveToWindow() {
            super.didMoveToWindow()
            report()
            pollTask?.cancel()
            guard window != nil else { return }
            pollTask = Task { @MainActor [weak self] in
                for _ in 0..<30 {
                    try? await Task.sleep(for: .milliseconds(100))
                    guard !Task.isCancelled else { return }
                    self?.report()
                }
            }
        }

        private func report() {
            guard let insets = measuredInsets(), insets != lastReported else { return }
            lastReported = insets
            onChange?(insets)
        }

        private func measuredInsets() -> SearchFieldInsets? {
            guard window != nil,
                  let controller = owningViewController,
                  let searchBar = (controller.navigationController?.topViewController?.navigationItem.searchController
                    ?? controller.navigationItem.searchController)?.searchBar,
                  searchBar.window != nil else { return nil }
            let field = searchBar.convert(searchBar.bounds, to: nil)
            // Not this view's own bounds: they can grow by a fraction of a point with the insets it
            // reports, and the two would keep changing each other forever, freezing the app.
            let content = controller.view.convert(controller.view.safeAreaLayoutGuide.layoutFrame, to: nil)
            guard content.width > 0, field.width > content.width * 0.5 else { return nil }
            return SearchFieldInsets(
                leading: field.minX - content.minX,
                trailing: content.maxX - field.maxX
            )
        }
    }
}

private extension UIView {
    var owningViewController: UIViewController? {
        var responder: UIResponder? = self
        while let current = responder {
            if let controller = current as? UIViewController { return controller }
            responder = current.next
        }
        return nil
    }
}
