import UIKit

/// Shows the tool tips of the buttons on a Mac.
///
/// `help` gives them to UIKit, which only shows them in Mac Catalyst, and leaves out the buttons of the bars, whose
/// name is the one read by VoiceOver. Here they are handed over to AppKit, one at a time, as the pointer moves.
@MainActor
final class MacToolTips: NSObject {
    struct ToolTip: Equatable {
        let text: String
        let area: CGRect
    }

    private struct Shown {
        let toolTip: ToolTip
        let tag: Int
        /// AppKit asks the owner for the text and does not retain it.
        let owner: NSString
    }

    private typealias AddToolTip = @convention(c) (
        NSObject, Selector, CGRect, AnyObject, UnsafeMutableRawPointer?
    ) -> Int
    private typealias RemoveToolTip = @convention(c) (NSObject, Selector, Int) -> Void

    private static let addSelector = NSSelectorFromString("addToolTipRect:owner:userData:")
    private static let removeSelector = NSSelectorFromString("removeToolTip:")

    private weak var window: UIWindow?
    private weak var contentView: NSObject?
    private var shown: Shown?

    init?(window: UIWindow, macWindow: NSObject) {
        guard macWindow.responds(to: NSSelectorFromString("contentView")),
              let contentView = macWindow.value(forKey: "contentView") as? NSObject,
              contentView.responds(to: Self.addSelector),
              contentView.responds(to: Self.removeSelector) else {
            return nil
        }
        self.window = window
        self.contentView = contentView
        super.init()

        let hover = UIHoverGestureRecognizer(target: self, action: #selector(pointerMoved))
        hover.delegate = self
        window.addGestureRecognizer(hover)
    }

    /// AppKit measures from the bottom and in the size macOS draws the app, which is smaller than its own.
    static func appKitRect(of area: CGRect, in windowSize: CGSize, contentSize: CGSize, isFlipped: Bool) -> CGRect {
        guard windowSize.width > 0, windowSize.height > 0 else { return .zero }
        let horizontal = contentSize.width / windowSize.width
        let vertical = contentSize.height / windowSize.height
        let top = isFlipped ? area.minY : windowSize.height - area.maxY
        return CGRect(
            x: area.minX * horizontal,
            y: top * vertical,
            width: area.width * horizontal,
            height: area.height * vertical
        )
    }
}

extension MacToolTips: UIGestureRecognizerDelegate {
    func gestureRecognizer(
        _ gestureRecognizer: UIGestureRecognizer,
        shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer
    ) -> Bool {
        true
    }
}

private extension MacToolTips {
    @objc
    func pointerMoved(_ recognizer: UIHoverGestureRecognizer) {
        switch recognizer.state {
        case .began, .changed: show(toolTip(at: recognizer.location(in: window)))
        default: show(nil)
        }
    }

    func toolTip(at point: CGPoint) -> ToolTip? {
        guard let window else { return nil }
        var candidate = window.hitTest(point, with: nil)
        while let view = candidate {
            for interaction in view.interactions.compactMap({ $0 as? UIToolTipInteraction }) where interaction.isEnabled {
                if let toolTip = toolTip(of: interaction, in: view, at: point) { return toolTip }
            }
            if let name = nameOfIcon(view) {
                return ToolTip(text: name, area: view.convert(view.bounds, to: window))
            }
            candidate = view.superview
        }
        return nil
    }

    /// - Returns: Nothing for buttons that already show their name.
    func nameOfIcon(_ view: UIView) -> String? {
        guard view is UIControl, !(view is UITextField), view.accessibilityTraits.contains(.button),
              let name = view.accessibilityLabel, !name.isEmpty, !shows(name, in: view) else {
            return nil
        }
        return name
    }

    func shows(_ text: String, in view: UIView) -> Bool {
        (view as? UILabel)?.text == text || view.subviews.contains { shows(text, in: $0) }
    }

    func toolTip(of interaction: UIToolTipInteraction, in view: UIView, at point: CGPoint) -> ToolTip? {
        let configuration = interaction.delegate?.toolTipInteraction?(
            interaction,
            configurationAt: view.convert(point, from: window)
        )
        guard let text = configuration?.toolTip ?? interaction.defaultToolTip, !text.isEmpty else { return nil }
        let source = configuration?.sourceRect ?? .null
        let area = source.isNull ? view.bounds : source
        return ToolTip(text: text, area: view.convert(area, to: window))
    }

    func show(_ toolTip: ToolTip?) {
        guard toolTip != shown?.toolTip, let contentView, let window else { return }

        if let shown {
            let remove = unsafeBitCast(contentView.method(for: Self.removeSelector), to: RemoveToolTip.self)
            remove(contentView, Self.removeSelector, shown.tag)
        }
        shown = nil

        guard let toolTip,
              let contentSize = (contentView.value(forKey: "bounds") as? NSValue)?.cgRectValue.size else {
            return
        }
        let area = Self.appKitRect(
            of: toolTip.area,
            in: window.bounds.size,
            contentSize: contentSize,
            isFlipped: contentView.value(forKey: "flipped") as? Bool ?? false
        )
        let owner = toolTip.text as NSString
        let add = unsafeBitCast(contentView.method(for: Self.addSelector), to: AddToolTip.self)
        shown = Shown(toolTip: toolTip, tag: add(contentView, Self.addSelector, area, owner, nil), owner: owner)
    }
}
