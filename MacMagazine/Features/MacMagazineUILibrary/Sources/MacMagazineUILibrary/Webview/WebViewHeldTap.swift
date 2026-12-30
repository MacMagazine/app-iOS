import SwiftUI
import UIKit
import WebKit

/// While a page is still moving, iOS takes a tap as a request to stop it and never tells the page. At the end of
/// a post that swallows the first tap on a button the user already sees in place, so this reports the area of
/// those taps, in the coordinates of the document.
struct WebViewHeldTap: UIViewRepresentable {
    let action: @MainActor (CGRect) -> Void

    func makeUIView(context: Context) -> InstallerView {
        InstallerView()
    }

    func updateUIView(_ uiView: InstallerView, context: Context) {
        uiView.action = action
    }

    /// How far from its end the page can be, in points, for a tap to be meant for what is on screen.
    /// Further up, a tap on a moving page only stops it.
    static let endDistance: CGFloat = 60

    /// A page that bounces back from its end does not count as decelerating, but it is past the end.
    static func isHeld(isDecelerating: Bool, offset: CGFloat, endOffset: CGFloat) -> Bool {
        offset > endOffset + 0.5 || (isDecelerating && offset >= endOffset - endDistance)
    }

    /// What the finger touched plus what is about to stop under it, as the content is still on its way back.
    static func touchedArea(at point: CGPoint, offset: CGFloat, endOffset: CGFloat) -> CGRect {
        let distance = max(0, offset - endOffset)
        return CGRect(x: point.x, y: point.y - distance, width: 0, height: distance)
    }

    final class InstallerView: UIView, UIGestureRecognizerDelegate {
        var action: (@MainActor (CGRect) -> Void)?

        private weak var installedScrollView: UIScrollView?
        private var installTask: Task<Void, Never>?
        private var touchedArea: CGRect = .zero
        private lazy var tapGesture: UITapGestureRecognizer = {
            let gesture = UITapGestureRecognizer(target: self, action: #selector(tapped))
            gesture.cancelsTouchesInView = false
            gesture.delegate = self
            return gesture
        }()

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
            guard installedScrollView == nil, let scrollView = closestWebView()?.scrollView else { return }
            scrollView.addGestureRecognizer(tapGesture)
            installedScrollView = scrollView
        }

        private func uninstall() {
            installedScrollView?.removeGestureRecognizer(tapGesture)
            installedScrollView = nil
        }

        @objc
        private func tapped() {
            action?(touchedArea)
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard let scrollView = installedScrollView else { return false }
            let inset = scrollView.adjustedContentInset
            let endOffset = max(-inset.top, scrollView.contentSize.height + inset.bottom - scrollView.bounds.height)
            guard WebViewHeldTap.isHeld(
                isDecelerating: scrollView.isDecelerating,
                offset: scrollView.contentOffset.y,
                endOffset: endOffset
            ) else { return false }
            touchedArea = WebViewHeldTap.touchedArea(
                at: touch.location(in: scrollView),
                offset: scrollView.contentOffset.y,
                endOffset: endOffset
            ).applying(CGAffineTransform(scaleX: 1 / scrollView.zoomScale, y: 1 / scrollView.zoomScale))
            return true
        }

        func gestureRecognizer(
            _ gestureRecognizer: UIGestureRecognizer,
            shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
        ) -> Bool {
            true
        }
    }
}
