import SwiftUI
import UIKit
import WebKit

/// SwiftUI's `refreshable` does nothing on `WebView`, so this installs a `UIRefreshControl`
/// on the scroll view of the web view it sits next to.
struct WebViewPullToRefresh: UIViewRepresentable {
    let action: @MainActor () async -> Void

    func makeUIView(context: Context) -> InstallerView {
        InstallerView()
    }

    func updateUIView(_ uiView: InstallerView, context: Context) {
        uiView.action = action
    }

    final class InstallerView: UIView {
        var action: (@MainActor () async -> Void)?
        private weak var installedScrollView: UIScrollView?
        private var installTask: Task<Void, Never>?

        override func didMoveToWindow() {
            super.didMoveToWindow()
            installTask?.cancel()
            guard window != nil else { return }
            installTask = Task { @MainActor [weak self] in
                // The WKWebView is created by SwiftUI after this view, so wait for it to show up.
                for _ in 0..<50 {
                    guard let self, !Task.isCancelled else { return }
                    install()
                    if installedScrollView != nil { return }
                    try? await Task.sleep(for: .milliseconds(100))
                }
            }
        }

        private func install() {
            guard installedScrollView == nil, let webView = siblingWebView() else { return }
            let control = UIRefreshControl()
            control.addAction(UIAction { [weak self, weak control] _ in
                guard let self else { return }
                Task { @MainActor in
                    await self.action?()
                    control?.endRefreshing()
                }
            }, for: .valueChanged)
            webView.scrollView.refreshControl = control
            installedScrollView = webView.scrollView
        }

        private func siblingWebView() -> WKWebView? {
            var ancestor = superview
            while let current = ancestor {
                if let webView = current.firstDescendant(ofType: WKWebView.self) {
                    return webView
                }
                ancestor = current.superview
            }
            return nil
        }
    }
}

private extension UIView {
    func firstDescendant<T: UIView>(ofType type: T.Type) -> T? {
        for subview in subviews {
            if let match = subview as? T ?? subview.firstDescendant(ofType: type) {
                return match
            }
        }
        return nil
    }
}
