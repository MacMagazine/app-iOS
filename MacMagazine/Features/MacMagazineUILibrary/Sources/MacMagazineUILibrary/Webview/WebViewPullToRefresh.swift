import SwiftUI
import UIKit
import WebKit

/// SwiftUI's `refreshable` does nothing on `WebView`, and a `UIRefreshControl` on its scroll view is drawn
/// behind the navigation bar. So this watches the scroll view of the web view it sits next to, reports how far
/// the user has pulled, and runs `action` when the finger is lifted past `WebViewPullToRefresh.threshold`.
struct WebViewPullToRefresh: UIViewRepresentable {
    static let threshold: CGFloat = 80

    let onProgress: @MainActor (CGFloat) -> Void
    let action: @MainActor () async -> Void

    func makeUIView(context: Context) -> InstallerView {
        InstallerView()
    }

    func updateUIView(_ uiView: InstallerView, context: Context) {
        uiView.onProgress = onProgress
        uiView.action = action
    }

    final class InstallerView: UIView {
        var onProgress: (@MainActor (CGFloat) -> Void)?
        var action: (@MainActor () async -> Void)?

        private weak var installedScrollView: UIScrollView?
        private var offsetObservation: NSKeyValueObservation?
        private var installTask: Task<Void, Never>?
        private var progress: CGFloat = 0
        private var isRefreshing = false

        override func didMoveToWindow() {
            super.didMoveToWindow()
            installTask?.cancel()
            guard window != nil else {
                uninstall()
                return
            }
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
            let scrollView = webView.scrollView
            offsetObservation = scrollView.observe(\.contentOffset) { [weak self] scrollView, _ in
                MainActor.assumeIsolated { self?.offsetChanged(in: scrollView) }
            }
            scrollView.panGestureRecognizer.addTarget(self, action: #selector(panChanged(_:)))
            installedScrollView = scrollView
        }

        private func uninstall() {
            offsetObservation = nil
            installedScrollView?.panGestureRecognizer.removeTarget(self, action: #selector(panChanged(_:)))
            installedScrollView = nil
            report(0)
        }

        private func offsetChanged(in scrollView: UIScrollView) {
            guard !isRefreshing else { return }
            let overscroll = -(scrollView.contentOffset.y + scrollView.adjustedContentInset.top)
            report(min(1, max(0, overscroll / WebViewPullToRefresh.threshold)))
        }

        @objc
        private func panChanged(_ gesture: UIPanGestureRecognizer) {
            guard gesture.state == .ended || gesture.state == .cancelled, progress >= 1, !isRefreshing else { return }
            isRefreshing = true
            report(0)
            Task { @MainActor [weak self] in
                await self?.action?()
                self?.isRefreshing = false
            }
        }

        private func report(_ value: CGFloat) {
            progress = value
            onProgress?(value)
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
