import SwiftUI
import UIKit
import WebKit

extension View {
    /// SwiftUI's `scrollEdgeEffectStyle` does not reach the scroll view inside `WebView`,
    /// which keeps the hard cutoff with a dividing line under the navigation bar.
    func webViewSoftTopEdgeEffect() -> some View {
        background(WebViewScrollEdgeEffectBridge())
    }
}

private struct WebViewScrollEdgeEffectBridge: UIViewRepresentable {
    func makeUIView(context: Context) -> BridgeView {
        BridgeView()
    }

    func updateUIView(_ uiView: BridgeView, context: Context) {
        uiView.applySoftEdgeEffect()
    }
}

private final class BridgeView: UIView {
    private weak var observedWebView: WKWebView?
    private var loadingObservation: NSKeyValueObservation?
    private var offsetObservation: NSKeyValueObservation?
    private var needsTopReset = true

    override init(frame: CGRect) {
        super.init(frame: frame)
        isUserInteractionEnabled = false
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        applySoftEdgeEffect()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        applySoftEdgeEffect()
    }

    func applySoftEdgeEffect() {
        guard let webView = closestWebView() else { return }
        let scrollView = webView.scrollView
        scrollView.topEdgeEffect.style = .soft
        scrollView.topEdgeEffect.isHidden = ProcessInfo.processInfo.isiOSAppOnMac
        applyTopInset(hostingSafeAreaTop, to: scrollView)
        observeReloads(of: webView)
    }

    /// WebKit repositions a freshly loaded page near offset 0, ignoring `contentInset`, which would leave
    /// the top of the page under the navigation bar. After each load starts, keep the page below the bar
    /// until the user touches it.
    private func observeReloads(of webView: WKWebView) {
        guard observedWebView !== webView else { return }
        observedWebView = webView
        loadingObservation = webView.observe(\.isLoading) { [weak self] webView, _ in
            MainActor.assumeIsolated {
                if webView.isLoading { self?.needsTopReset = true }
            }
        }
        offsetObservation = webView.scrollView.observe(\.contentOffset) { [weak self] scrollView, _ in
            MainActor.assumeIsolated { self?.offsetChanged(in: scrollView) }
        }
    }

    private func offsetChanged(in scrollView: UIScrollView) {
        if scrollView.isTracking || scrollView.isDragging {
            needsTopReset = false
            return
        }
        let inset = scrollView.contentInset.top
        guard needsTopReset, inset > 0, !scrollView.isDecelerating, scrollView.contentOffset.y > -inset else { return }
        scrollView.contentOffset.y = -inset
    }

    private var hostingSafeAreaTop: CGFloat {
        var responder: UIResponder? = self
        while let current = responder {
            if let controller = current as? UIViewController {
                return controller.view.safeAreaInsets.top
            }
            responder = current.next
        }
        return 0
    }

    private func applyTopInset(_ inset: CGFloat, to scrollView: UIScrollView) {
        let previous = scrollView.contentInset.top
        guard inset != previous else { return }
        let wasAtTop = scrollView.contentOffset.y <= -previous
        scrollView.contentInset.top = inset
        if wasAtTop {
            scrollView.contentOffset.y = -inset
        }
    }

    private func closestWebView() -> WKWebView? {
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
