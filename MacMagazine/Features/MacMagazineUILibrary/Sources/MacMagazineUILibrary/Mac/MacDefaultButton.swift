import UIKit

/// A real macOS push button after the content of a window, on the trailing side, answering to Return.
///
/// UIKit only draws Mac buttons in Mac Catalyst apps, so AppKit is reached through the runtime like in
/// `MacTitleBar`. When something is missing nothing is added, and the window shows its own button instead.
@MainActor
final class MacDefaultButton: NSObject {
    static let margin: CGFloat = 20
    /// Room the content leaves for the button at its end, in the points of the app.
    static let reservedHeight: CGFloat = 90

    private static let pushBezel = 1
    private static let largeControl = 3
    private static let minimumWidth: CGFloat = 76
    private static let flexibleLeadingMargin = 1 << 0
    private static let flexibleLowerMargin = 1 << 3
    private static let flexibleUpperMargin = 1 << 5

    /// A hidden button does not answer to Return either.
    var isHidden = false {
        didSet { button.setValue(isHidden, forKey: "hidden") }
    }

    /// Where the content ends, from the top of the window, in the points of the app.
    var contentEnd: CGFloat = 0 {
        didSet { updateFrame() }
    }

    /// Replaces the accent color of the system.
    var tint: UIColor? {
        didSet { applyTint() }
    }

    private var isFlipped: Bool { contentView.value(forKey: "flipped") as? Bool ?? false }

    private let button: NSObject
    private let contentView: NSObject
    private weak var window: UIWindow?
    private let action: () -> Void

    private init(button: NSObject, contentView: NSObject, window: UIWindow, action: @escaping () -> Void) {
        self.button = button
        self.contentView = contentView
        self.window = window
        self.action = action
    }

    /// The returned object has to be kept while the window is open: AppKit does not retain targets.
    static func add(
        titled title: String,
        to window: UIWindow,
        macWindow: NSObject,
        action: @escaping () -> Void
    ) -> MacDefaultButton? {
        guard macWindow.responds(to: NSSelectorFromString("contentView")),
              let contentView = macWindow.value(forKey: "contentView") as? NSObject,
              contentView.responds(to: NSSelectorFromString("bounds")),
              let buttonClass = NSClassFromString("NSButton") as? NSObject.Type else {
            return nil
        }
        let button = buttonClass.init()
        let selectors = [
            "setTitle:", "setBezelStyle:", "setControlSize:", "setKeyEquivalent:", "setTarget:", "setAction:",
            "setFrame:", "setAutoresizingMask:", "setHidden:", "intrinsicContentSize"
        ]
        guard selectors.allSatisfy({ button.responds(to: NSSelectorFromString($0)) }),
              contentView.responds(to: NSSelectorFromString("addSubview:")) else {
            return nil
        }

        let target = MacDefaultButton(button: button, contentView: contentView, window: window, action: action)
        button.setValue(title, forKey: "title")
        button.setValue(pushBezel, forKey: "bezelStyle")
        button.setValue(largeControl, forKey: "controlSize")
        button.setValue("\r", forKey: "keyEquivalent")
        button.setValue(target, forKey: "target")
        set(#selector(press), asActionOf: button)

        target.updateFrame()
        let marginBelow = target.isFlipped ? flexibleUpperMargin : flexibleLowerMargin
        button.setValue(flexibleLeadingMargin | marginBelow, forKey: "autoresizingMask")
        _ = contentView.perform(NSSelectorFromString("addSubview:"), with: button)
        return target
    }

    static func frame(for content: CGSize, in bounds: CGRect, isFlipped: Bool, contentEnd: CGFloat) -> CGRect {
        let width = max(content.width, minimumWidth)
        let bottom = contentEnd - margin
        return CGRect(
            x: bounds.maxX - width - margin,
            y: isFlipped ? bounds.minY + bottom - content.height : bounds.maxY - bottom,
            width: width,
            height: content.height
        )
    }

    private func applyTint() {
        let selector = NSSelectorFromString("colorWithCGColor:")
        guard let tint,
              button.responds(to: NSSelectorFromString("setBezelColor:")),
              let colorClass = NSClassFromString("NSColor") as? NSObject.Type,
              colorClass.responds(to: selector),
              let color = colorClass.perform(selector, with: tint.cgColor)?.takeUnretainedValue() else {
            return
        }
        button.setValue(color, forKey: "bezelColor")
    }

    /// macOS scales iPad apps down, so distances of the app are longer than the ones of its window.
    private func updateFrame() {
        guard let bounds = (contentView.value(forKey: "bounds") as? NSValue)?.cgRectValue,
              let window, window.bounds.width > 0 else { return }
        let frame = Self.frame(
            for: (button.value(forKey: "intrinsicContentSize") as? NSValue)?.cgSizeValue ?? .zero,
            in: bounds,
            isFlipped: isFlipped,
            contentEnd: contentEnd * bounds.width / window.bounds.width
        )
        button.setValue(NSValue(cgRect: frame), forKey: "frame")
    }

    private static func set(_ action: Selector, asActionOf button: NSObject) {
        typealias ActionSetter = @convention(c) (NSObject, Selector, Selector) -> Void
        let selector = NSSelectorFromString("setAction:")
        unsafeBitCast(button.method(for: selector), to: ActionSetter.self)(button, selector, action)
    }

    @objc
    private func press() {
        action()
    }
}
