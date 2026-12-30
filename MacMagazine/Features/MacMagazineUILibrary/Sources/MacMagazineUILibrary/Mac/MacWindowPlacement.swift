import UIKit

/// Centers a Mac window the first time it opens and brings it back to where it was left from then on.
@MainActor
enum MacWindowPlacement {
    /// AppKit's own frame saving is used, so the position survives closing the window, not only the app.
    static func place(_ window: NSObject, options: MacWindowOptions, among windows: [NSObject]) {
        let name = options.name
        let selectors = [
            "frame", "setFrameOrigin:", "setContentSize:", "screen",
            "frameAutosaveName", "setFrameAutosaveName:", "setFrameUsingName:"
        ]
        guard selectors.allSatisfy({ window.responds(to: NSSelectorFromString($0)) }),
              !isInUse(name, by: windows) else {
            return
        }

        leaveOutOfStateRestoration(window)
        if hasSavedFrame(named: name) {
            _ = window.perform(NSSelectorFromString("setFrameUsingName:"), with: name)
        } else {
            center(window, resizing: options.opensProportionalToScreen)
        }
        _ = window.perform(NSSelectorFromString("setFrameAutosaveName:"), with: name)
    }

    /// Large enough to be comfortable on a laptop, without stretching the content on an external display.
    static func initialSize(in area: CGRect) -> CGSize {
        CGSize(
            width: min(area.width * 0.75, 1680).rounded(),
            height: min(area.height * 0.88, 1120).rounded()
        )
    }

    static func centeredOrigin(of size: CGSize, in area: CGRect) -> CGPoint {
        CGPoint(
            x: (area.midX - size.width / 2).rounded(),
            y: (area.midY - size.height / 2).rounded()
        )
    }
}

private extension MacWindowPlacement {
    /// macOS reopens windows as they were almost a second after they show up. With two mechanisms in charge of
    /// the same frame, the window would visibly jump whenever they disagree.
    static func leaveOutOfStateRestoration(_ window: NSObject) {
        guard window.responds(to: NSSelectorFromString("setRestorable:")) else { return }
        window.setValue(false, forKey: "restorable")
    }

    /// A second main window keeps the position macOS picks, otherwise it would cover the first one.
    static func isInUse(_ name: String, by windows: [NSObject]) -> Bool {
        windows.contains { window in
            window.responds(to: NSSelectorFromString("frameAutosaveName"))
                && window.value(forKey: "frameAutosaveName") as? String == name
        }
    }

    static func hasSavedFrame(named name: String) -> Bool {
        UserDefaults.standard.string(forKey: "NSWindow Frame \(name)") != nil
    }

    static func center(_ window: NSObject, resizing: Bool) {
        guard let screen = window.value(forKey: "screen") as? NSObject,
              screen.responds(to: NSSelectorFromString("visibleFrame")),
              let area = (screen.value(forKey: "visibleFrame") as? NSValue)?.cgRectValue,
              let frame = (window.value(forKey: "frame") as? NSValue)?.cgRectValue else {
            return
        }
        let size = resizing ? initialSize(in: area) : frame.size
        if resizing {
            window.setValue(NSValue(cgSize: size), forKey: "contentSize")
        }
        window.setValue(NSValue(cgPoint: centeredOrigin(of: size, in: area)), forKey: "frameOrigin")
    }
}
