import UIKit

/// Changes the height of a Mac window the way AppKit settings windows do: the top stays, the bottom moves.
///
/// Changing `sizeRestrictions` resizes the window at once, so the AppKit frame is moved step by step instead.
@MainActor
enum MacWindowHeight {
    private static let duration: TimeInterval = 0.22
    private static let stepInterval = Duration.milliseconds(8)

    /// - Returns: Whether the window got to the new height, which does not happen when a newer change cancels it.
    static func animate(_ window: NSObject, to height: CGFloat) async -> Bool {
        let selectors = ["frame", "setFrame:display:", "screen"]
        guard selectors.allSatisfy({ window.responds(to: NSSelectorFromString($0)) }),
              let start = (window.value(forKey: "frame") as? NSValue)?.cgRectValue else {
            return true
        }

        let end = frame(start, withHeight: height, in: visibleArea(around: window))
        let startTime = CACurrentMediaTime()
        var progress: CGFloat = 0
        while progress < 1 {
            do {
                try await Task.sleep(for: stepInterval)
            } catch {
                return false
            }
            progress = min((CACurrentMediaTime() - startTime) / duration, 1)
            set(interpolate(from: start, to: end, progress: progress), on: window)
        }
        return true
    }

    /// AppKit counts from the bottom of the screen. The window only moves up when it would leave the screen.
    static func frame(_ frame: CGRect, withHeight height: CGFloat, in area: CGRect?) -> CGRect {
        var result = frame
        result.size.height = height
        result.origin.y = frame.maxY - height
        if let area, result.minY < area.minY {
            result.origin.y = min(area.minY, area.maxY - height)
        }
        return result
    }

    static func interpolate(from start: CGRect, to end: CGRect, progress: CGFloat) -> CGRect {
        let eased = progress * progress * (3 - 2 * progress)
        let top = (start.maxY + (end.maxY - start.maxY) * eased).rounded()
        let height = (start.height + (end.height - start.height) * eased).rounded()
        return CGRect(x: end.minX, y: top - height, width: end.width, height: height)
    }
}

private extension MacWindowHeight {
    static func visibleArea(around window: NSObject) -> CGRect? {
        guard let screen = window.value(forKey: "screen") as? NSObject,
              screen.responds(to: NSSelectorFromString("visibleFrame")) else {
            return nil
        }
        return (screen.value(forKey: "visibleFrame") as? NSValue)?.cgRectValue
    }

    static func set(_ frame: CGRect, on window: NSObject) {
        typealias FrameSetter = @convention(c) (NSObject, Selector, CGRect, ObjCBool) -> Void
        let selector = NSSelectorFromString("setFrame:display:")
        unsafeBitCast(window.method(for: selector), to: FrameSetter.self)(window, selector, frame, true)
    }
}
