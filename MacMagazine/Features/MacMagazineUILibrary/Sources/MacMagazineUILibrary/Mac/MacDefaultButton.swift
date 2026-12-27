import UIKit

/// A real macOS push button in the bottom trailing corner of a window, answering to Return.
///
/// UIKit only draws Mac buttons in Mac Catalyst apps, so AppKit is reached through the runtime like in
/// `MacTitleBar`. When something is missing nothing is added, and the window shows its own button instead.
@MainActor
final class MacDefaultButton: NSObject {
    static let margin: CGFloat = 20

    private static let pushBezel = 1
    private static let largeControl = 3
    private static let minimumWidth: CGFloat = 76
    /// The button stays by the trailing and bottom edges: flexible left margin and, by default, bottom-up y axis.
    private static let flexibleLeadingMargin = 1

    private let button: NSObject
    private let action: () -> Void

    private init(button: NSObject, action: @escaping () -> Void) {
        self.button = button
        self.action = action
    }

    /// The app can have its own theme, while AppKit follows the one of the system.
    func follow(_ style: UIUserInterfaceStyle) {
        let selector = NSSelectorFromString("appearanceNamed:")
        guard button.responds(to: NSSelectorFromString("setAppearance:")),
              let appearanceClass = NSClassFromString("NSAppearance") as? NSObject.Type,
              appearanceClass.responds(to: selector) else {
            return
        }
        let name = style == .dark ? "NSAppearanceNameDarkAqua" : "NSAppearanceNameAqua"
        let appearance = appearanceClass.perform(selector, with: name)?.takeUnretainedValue()
        button.setValue(appearance, forKey: "appearance")
    }

    /// The returned object has to be kept while the window is open: AppKit does not retain targets.
    static func add(titled title: String, to window: NSObject, action: @escaping () -> Void) -> MacDefaultButton? {
        guard window.responds(to: NSSelectorFromString("contentView")),
              let contentView = window.value(forKey: "contentView") as? NSObject,
              let bounds = (contentView.value(forKey: "bounds") as? NSValue)?.cgRectValue,
              let buttonClass = NSClassFromString("NSButton") as? NSObject.Type else {
            return nil
        }
        let button = buttonClass.init()
        let selectors = [
            "setTitle:", "setBezelStyle:", "setControlSize:", "setKeyEquivalent:", "setTarget:", "setAction:",
            "setFrame:", "setAutoresizingMask:", "intrinsicContentSize"
        ]
        guard selectors.allSatisfy({ button.responds(to: NSSelectorFromString($0)) }),
              contentView.responds(to: NSSelectorFromString("addSubview:")) else {
            return nil
        }

        let target = MacDefaultButton(button: button, action: action)
        button.setValue(title, forKey: "title")
        button.setValue(pushBezel, forKey: "bezelStyle")
        button.setValue(largeControl, forKey: "controlSize")
        button.setValue("\r", forKey: "keyEquivalent")
        button.setValue(target, forKey: "target")
        set(#selector(press), asActionOf: button)

        let content = (button.value(forKey: "intrinsicContentSize") as? NSValue)?.cgSizeValue ?? .zero
        let isFlipped = contentView.value(forKey: "flipped") as? Bool ?? false
        let frame = frame(for: content, in: bounds, isFlipped: isFlipped)
        button.setValue(NSValue(cgRect: frame), forKey: "frame")
        button.setValue(flexibleLeadingMargin, forKey: "autoresizingMask")
        _ = contentView.perform(NSSelectorFromString("addSubview:"), with: button)
        return target
    }

    static func frame(for content: CGSize, in bounds: CGRect, isFlipped: Bool) -> CGRect {
        let width = max(content.width, minimumWidth)
        return CGRect(
            x: bounds.maxX - width - margin,
            y: isFlipped ? bounds.maxY - content.height - margin : bounds.minY + margin,
            width: width,
            height: content.height
        )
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
