import UIKit

/// Takes the empty toolbar away in full screen, where macOS draws it as an opaque bar over the content.
@MainActor
final class MacFullScreen: NSObject {
    private static let fullScreenMask: UInt = 1 << 14

    private weak var window: NSObject?

    init(window: NSObject) {
        self.window = window
        super.init()

        let center = NotificationCenter.default
        center.addObserver(
            self,
            selector: #selector(hideToolbar),
            name: Notification.Name("NSWindowWillEnterFullScreenNotification"),
            object: window
        )
        center.addObserver(
            self,
            selector: #selector(showToolbar),
            name: Notification.Name("NSWindowWillExitFullScreenNotification"),
            object: window
        )
        if Self.contains(window) { hideToolbar() }
    }

    static func contains(_ window: NSObject) -> Bool {
        guard let styleMask = (window.value(forKey: "styleMask") as? NSNumber)?.uintValue else { return false }
        return isFullScreen(styleMask: styleMask)
    }

    static func isFullScreen(styleMask: UInt) -> Bool {
        styleMask & fullScreenMask != 0
    }

    @objc
    private func hideToolbar() {
        setToolbar(visible: false)
    }

    @objc
    private func showToolbar() {
        setToolbar(visible: true)
    }

    private func setToolbar(visible: Bool) {
        guard let toolbar = window?.value(forKey: "toolbar") as? NSObject,
              toolbar.responds(to: NSSelectorFromString("setVisible:")) else {
            return
        }
        toolbar.setValue(visible, forKey: "visible")
    }
}
