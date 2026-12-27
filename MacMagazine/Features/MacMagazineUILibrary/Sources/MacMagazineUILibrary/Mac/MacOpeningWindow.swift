import UIKit

/// Gets hold of the AppKit window of a scene that is connecting before macOS shows it, so it is already in its
/// final place and size when it appears.
@MainActor
final class MacOpeningWindow: NSObject {
    private(set) var window: NSObject?
    private let options: MacWindowOptions

    init(options: MacWindowOptions) {
        self.options = options
        super.init()
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(windowDidUpdate),
            name: Notification.Name("NSWindowDidUpdateNotification"),
            object: nil
        )
    }

    @objc
    private func windowDidUpdate(_ notification: Notification) {
        guard window == nil,
              let candidate = notification.object as? NSObject,
              MacTitleBar.isAboutToOpen(candidate) else {
            return
        }
        window = candidate
        MacTitleBar.prepare(candidate, options: options)
    }
}
