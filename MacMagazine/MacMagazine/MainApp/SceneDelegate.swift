import FeedLibrary
import LoggerLibrary
import MacMagazineLibrary
import SwiftUI
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private lazy var pushNotification = PushNotification.shared
    private var viewModel: MainViewModel?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }

        let viewModel = MainViewModel(pushNotification: pushNotification)
        self.viewModel = viewModel
        viewModel.dismissPresentedScreens = { [weak self] in
            self?.window?.rootViewController?.dismiss(animated: true)
        }

        window = UIWindow(windowScene: windowScene)
        window?.rootViewController = UIHostingController(rootView: SceneView(viewModel: viewModel))
        window?.makeKeyAndVisible()

        if let shortcutItem = connectionOptions.shortcutItem {
            ShortcutManager.shared.pendingShortcut = shortcutItem
        }
        openDeepLink(from: connectionOptions.urlContexts)
        openUniversalLink(from: connectionOptions.userActivities)
        openHandoff(from: connectionOptions.userActivities)
    }

    func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
        openDeepLink(from: URLContexts)
    }

    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        openUniversalLink(from: [userActivity])
        openHandoff(from: [userActivity])
    }

    func windowScene(_ windowScene: UIWindowScene,
                     performActionFor shortcutItem: UIApplicationShortcutItem,
                     completionHandler: @escaping (Bool) -> Void) {
        ShortcutManager.shared.process(shortcut: shortcutItem)
        completionHandler(true)
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        pushNotification.resetBadge()
        Task {
            await pushNotification.syncSubscriptionState()
        }
    }
}

private extension SceneDelegate {
    func openDeepLink(from contexts: Set<UIOpenURLContext>) {
        guard let url = contexts.first?.url else { return }
        viewModel?.openDeepLink(url)
    }

    func openUniversalLink(from activities: Set<NSUserActivity>) {
        guard let url = activities
            .first(where: { $0.activityType == NSUserActivityTypeBrowsingWeb })?
            .webpageURL else { return }
        viewModel?.openDeepLink(url, source: "universal_link")
    }

    func openHandoff(from activities: Set<NSUserActivity>) {
        guard let url = activities
            .first(where: { $0.activityType == ReadingActivity.type })?
            .webpageURL else { return }
        viewModel?.openDeepLink(url, source: "handoff")
    }
}
