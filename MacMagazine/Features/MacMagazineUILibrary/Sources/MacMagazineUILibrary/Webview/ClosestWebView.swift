import UIKit
import WebKit

extension UIView {
    /// The web view SwiftUI created next to this view, which `WebView` does not expose.
    func closestWebView() -> WKWebView? {
        var ancestor = superview
        while let current = ancestor {
            if let webView = current.firstDescendant(ofType: WKWebView.self) {
                return webView
            }
            ancestor = current.superview
        }
        return nil
    }

    private func firstDescendant<T: UIView>(ofType type: T.Type) -> T? {
        for subview in subviews {
            if let match = subview as? T ?? subview.firstDescendant(ofType: type) {
                return match
            }
        }
        return nil
    }
}
