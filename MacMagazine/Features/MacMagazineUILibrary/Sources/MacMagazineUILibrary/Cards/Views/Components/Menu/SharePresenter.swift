import SwiftUI
import UIKit

/// Presents the system share sheet straight from the top view controller.
///
/// `ShareLink` inside a `Menu` or `contextMenu` anchors the sheet to the menu's presentation context,
/// which loses its position when the app returns from another app (issue #349).
@MainActor
public enum SharePresenter {
    public static func present(url: URL, title: String) {
        guard let presenter = topViewController(from: keyWindow?.rootViewController) else { return }

        let controller = UIActivityViewController(
            activityItems: [ShareItemSource(url: url, subject: title)],
            applicationActivities: nil
        )
        if let popover = controller.popoverPresentationController {
            popover.sourceView = presenter.view
            popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 0, height: 0)
            popover.permittedArrowDirections = []
        }
        presenter.present(controller, animated: true)
    }

    static func topViewController(from root: UIViewController?) -> UIViewController? {
        guard let root else { return nil }
        if let presented = root.presentedViewController {
            return topViewController(from: presented)
        }
        return root
    }

    private static var keyWindow: UIWindow? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .filter { $0.activationState == .foregroundActive }
            .flatMap(\.windows)
            .first(where: \.isKeyWindow)
    }
}

private final class ShareItemSource: NSObject, UIActivityItemSource {
    private let url: URL
    private let subject: String

    init(url: URL, subject: String) {
        self.url = url
        self.subject = subject
    }

    func activityViewControllerPlaceholderItem(_ activityViewController: UIActivityViewController) -> Any {
        url
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        itemForActivityType activityType: UIActivity.ActivityType?
    ) -> Any? {
        url
    }

    func activityViewController(
        _ activityViewController: UIActivityViewController,
        subjectForActivityType activityType: UIActivity.ActivityType?
    ) -> String {
        subject
    }
}
