import UIKit

/// Lets the translucent material macOS puts behind every window show through the sidebar, as in its own apps.
@MainActor
enum MacSidebarMaterial {
    private static let sidebar = 7
    private static let behindWindow = 0

    /// - Returns: Whether the view that draws the material was found.
    static func show(in macWindow: NSObject) -> Bool {
        guard let effectClass = NSClassFromString("NSVisualEffectView"),
              macWindow.responds(to: NSSelectorFromString("contentView")),
              let frameView = (macWindow.value(forKey: "contentView") as? NSObject)?
                  .value(forKey: "superview") as? NSObject,
              let views = frameView.value(forKey: "subviews") as? [NSObject],
              let effectView = views.first(where: { $0.isKind(of: effectClass) }) else {
            return false
        }
        effectView.setValue(sidebar, forKey: "material")
        effectView.setValue(behindWindow, forKey: "blendingMode")
        return true
    }

    /// Takes away what is opaque behind the sidebar: the split view, the views around it, and the content, which
    /// on iPadOS goes on under the sidebar.
    static func uncover(in controller: UIViewController) {
        controller.view.backgroundColor = .clear
        for splitViewController in splitViewControllers(in: controller) {
            splitViewController.view.backgroundColor = .clear
            if let content = splitViewController.viewController(for: .secondary)?.view {
                clip(content, from: content.safeAreaInsets.left)
            }
        }
    }

    private static func clip(_ content: UIView, from leading: CGFloat) {
        let mask = content.mask ?? UIView()
        mask.backgroundColor = .black
        mask.frame = content.bounds.inset(by: UIEdgeInsets(top: 0, left: leading, bottom: 0, right: 0))
        if content.mask == nil { content.mask = mask }
    }

    private static func splitViewControllers(in controller: UIViewController) -> [UISplitViewController] {
        controller.children.flatMap { child in
            (child as? UISplitViewController).map { [$0] } ?? splitViewControllers(in: child)
        }
    }
}
