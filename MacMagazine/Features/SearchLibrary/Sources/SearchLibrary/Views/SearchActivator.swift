import SwiftUI
import UIKit

/// Activates the system search field of the enclosing navigation controller.
///
/// SwiftUI's `searchFocused`/`isPresented` do not expand a field that
/// `searchToolbarBehavior(.minimize)` collapsed into a toolbar button, so the
/// underlying `UISearchController` is activated directly.
struct SearchActivator: UIViewRepresentable {
    let isRequested: Bool
    let onActivated: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> UIView {
        UIView()
    }

    func updateUIView(_ view: UIView, context: Context) {
        guard isRequested, !context.coordinator.isScheduled else { return }
        context.coordinator.isScheduled = true
        Task { @MainActor [weak view, coordinator = context.coordinator] in
            try? await Task.sleep(for: .milliseconds(400))
            coordinator.isScheduled = false
            view?.owningViewController?.activateSearch()
            onActivated()
        }
    }

    final class Coordinator {
        var isScheduled = false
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

private extension UIViewController {
    func activateSearch() {
        let searchController = navigationController?.topViewController?.navigationItem.searchController
            ?? navigationItem.searchController
        searchController?.automaticallyShowsCancelButton = false
        searchController?.isActive = true
        searchController?.searchBar.searchTextField.becomeFirstResponder()
    }
}
