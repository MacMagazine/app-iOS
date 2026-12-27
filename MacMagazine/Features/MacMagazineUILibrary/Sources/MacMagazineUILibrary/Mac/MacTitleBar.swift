import UIKit

/// Hides the title bar macOS puts above an iPad app, letting the content reach the top of the window.
///
/// UIKit has no API for this in an iPad app running on a Mac: `preferredWindowingControlStyle` has no effect
/// there and `UITitlebar` is limited to Mac Catalyst. The AppKit window is reached through the runtime, and
/// only documented AppKit properties are used. If any of them is missing, the standard title bar stays.
@MainActor
enum MacTitleBar {
    private enum StyleMask {
        static let titled: UInt = 1 << 0
        static let fullSizeContentView: UInt = 1 << 15
    }

    private static let titleHidden = 1
    /// The empty toolbar lines the window buttons up with the navigation bar. The regular style is too tall:
    /// the scroll edge effect always covers the original title bar height.
    private static let compactToolbar = 4
    private static let closeButton = 0
    private static let miniaturizeButton = 1
    private static let zoomButton = 2
    private static let retryInterval = Duration.milliseconds(20)
    private static let maximumAttempts = 250

    /// The AppKit window is created shortly after the scene connects, hence the retries. They also look for a
    /// window that is already on screen, in case it could not be prepared before that.
    /// - Returns: The AppKit window, when found.
    static func hide(
        in window: UIWindow,
        opening: MacOpeningWindow,
        options: MacWindowOptions
    ) async -> NSObject? {
        disableWindowTabs()
        for _ in 0..<maximumAttempts {
            if let prepared = opening.window { return prepared }
            guard let windows = appKitWindows() else { return nil }
            if let match = windows.first(where: { hasVisibleTitleBar($0) && shows(window, in: $0) }) {
                prepare(match, options: options)
                return match
            }
            do {
                try await Task.sleep(for: retryInterval)
            } catch {
                return nil
            }
        }
        return nil
    }

    static func prepare(_ window: NSObject, options: MacWindowOptions) {
        extendContent(of: window)
        if !options.showsButtons { hideButtons(of: window) }
        if let title = options.title { window.setValue(title, forKey: "title") }
        MacWindowPlacement.place(window, options: options, among: appKitWindows() ?? [])
    }

    static func isAboutToOpen(_ window: NSObject) -> Bool {
        window.responds(to: NSSelectorFromString("isVisible"))
            && window.value(forKey: "visible") as? Bool == false
            && hasVisibleTitleBar(window)
    }

    static func needsExtendedContent(styleMask: UInt) -> Bool {
        styleMask & StyleMask.titled != 0 && styleMask & StyleMask.fullSizeContentView == 0
    }

    /// macOS scales iPad apps down, so an app window and its AppKit counterpart share proportions, not size.
    static func haveSameProportions(_ size: CGSize, _ other: CGSize) -> Bool {
        guard size.height > 0, other.height > 0 else { return false }
        return abs(size.width / size.height - other.width / other.height) < 0.01
    }
}

private extension MacTitleBar {
    /// Without tabs, macOS also leaves their items out of the menu bar.
    static func disableWindowTabs() {
        guard let windowClass = NSClassFromString("NSWindow") as? NSObject.Type,
              windowClass.responds(to: NSSelectorFromString("setAllowsAutomaticWindowTabbing:")) else {
            return
        }
        windowClass.setValue(false, forKey: "allowsAutomaticWindowTabbing")
    }

    static func appKitWindows() -> [NSObject]? {
        guard let applicationClass = NSClassFromString("NSApplication") as? NSObject.Type,
              applicationClass.responds(to: NSSelectorFromString("sharedApplication")),
              let application = applicationClass.value(forKey: "sharedApplication") as? NSObject,
              application.responds(to: NSSelectorFromString("windows")) else {
            return nil
        }
        return application.value(forKey: "windows") as? [NSObject]
    }

    static func hasVisibleTitleBar(_ window: NSObject) -> Bool {
        let selectors = [
            "styleMask", "setStyleMask:", "setTitle:", "setTitlebarAppearsTransparent:",
            "setTitleVisibility:", "setToolbar:", "setToolbarStyle:"
        ]
        guard selectors.allSatisfy({ window.responds(to: NSSelectorFromString($0)) }),
              !isPanel(window),
              let styleMask = styleMask(of: window) else {
            return false
        }
        return needsExtendedContent(styleMask: styleMask)
    }

    static func shows(_ window: UIWindow, in candidate: NSObject) -> Bool {
        ["frame", "contentLayoutRect"].contains { key in
            guard candidate.responds(to: NSSelectorFromString(key)),
                  let area = (candidate.value(forKey: key) as? NSValue)?.cgRectValue else {
                return false
            }
            return haveSameProportions(window.bounds.size, area.size)
        }
    }

    static func isPanel(_ window: NSObject) -> Bool {
        guard let panelClass = NSClassFromString("NSPanel") else { return false }
        return window.isKind(of: panelClass)
    }

    static func styleMask(of window: NSObject) -> UInt? {
        (window.value(forKey: "styleMask") as? NSNumber)?.uintValue
    }

    /// Hiding the buttons, instead of making the window not closable, keeps ⌘W working.
    static func hideButtons(of window: NSObject) {
        let selector = NSSelectorFromString("standardWindowButton:")
        guard window.responds(to: selector) else { return }

        typealias ButtonGetter = @convention(c) (NSObject, Selector, Int) -> NSObject?
        let button = unsafeBitCast(window.method(for: selector), to: ButtonGetter.self)
        for kind in [closeButton, miniaturizeButton, zoomButton] {
            button(window, selector, kind)?.setValue(true, forKey: "hidden")
        }
    }

    static func extendContent(of window: NSObject) {
        guard let styleMask = styleMask(of: window) else { return }
        window.setValue(NSNumber(value: styleMask | StyleMask.fullSizeContentView), forKey: "styleMask")
        window.setValue(true, forKey: "titlebarAppearsTransparent")
        window.setValue(titleHidden, forKey: "titleVisibility")

        if let toolbarClass = NSClassFromString("NSToolbar") as? NSObject.Type {
            window.setValue(toolbarClass.init(), forKey: "toolbar")
            window.setValue(compactToolbar, forKey: "toolbarStyle")
        }
    }
}
