import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI
import UIKit

class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    private static let minimumMacWindowSize = CGSize(width: 1000, height: 700)

    var window: UIWindow?
    private lazy var pushNotification = PushNotification.shared
    private var viewModel: MainViewModel?
    private var menuTarget: MenuTarget?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = (scene as? UIWindowScene) else { return }

        if SettingsWindow.isRequested(by: connectionOptions, in: session) {
            connectSettings(to: windowScene)
            return
        }
        if let openSession = otherMainSession(than: session) {
            replace(session, with: openSession)
            return
        }

        let viewModel = MainViewModel(pushNotification: pushNotification)
        self.viewModel = viewModel
        viewModel.dismissPresentedScreens = { [weak self] in
            self?.window?.rootViewController?.dismiss(animated: true)
        }
        let menuTarget = MenuTarget(viewModel: viewModel)
        self.menuTarget = menuTarget
        AppMenu.shared.target = menuTarget
        let content = SceneView(viewModel: viewModel)
            .environment(\.menuTarget, menuTarget)
            .environment(\.contentActions, menuTarget.content)

        window = UIWindow(windowScene: windowScene)
        window?.followTextSize()
        if ProcessInfo.processInfo.isiOSAppOnMac {
            windowScene.sizeRestrictions?.minimumSize = Self.minimumMacWindowSize
            showMacWindow(.main) { state in
                content.environment(\.macWindowState, state)
            }
        } else {
            window?.rootViewController = UIHostingController(rootView: content)
            window?.makeKeyAndVisible()
        }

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
        useForMenu()
        pushNotification.resetBadge()
        Task {
            await pushNotification.syncSubscriptionState()
        }
    }
}

// MARK: - Menu -

extension SceneDelegate {
    func sceneDidDisconnect(_ scene: UIScene) {
        if AppMenu.shared.target === menuTarget {
            AppMenu.shared.target = nil
        }
    }

    private func useForMenu() {
        guard let menuTarget else { return }
        AppMenu.shared.target = menuTarget
    }
}

// MARK: - Mac -

private extension SceneDelegate {
    @discardableResult
    func showMacWindow<Content: View>(
        _ options: MacWindowOptions,
        onConfirm: (() -> Void)? = nil,
        @ViewBuilder content: (MacWindowState) -> Content
    ) -> MacWindowState {
        let state = MacWindowState()
        state.onConfirm = onConfirm
        state.onActivate = { [weak self] in self?.useForMenu() }
        let controller = MacHostingController(rootView: content(state), state: state)
        window?.rootViewController = controller
        window?.makeKeyAndVisible()
        controller.hideTitleBar(options: options)
        return state
    }

    /// The app has a single main window on the Mac, but macOS can still ask for another one
    /// (e.g. when restoring the windows of a previous version).
    func otherMainSession(than session: UISceneSession) -> UISceneSession? {
        guard ProcessInfo.processInfo.isiOSAppOnMac else { return nil }
        return UIApplication.shared.connectedScenes.first { scene in
            scene.session != session && (scene.delegate as? SceneDelegate)?.menuTarget != nil
        }?.session
    }

    func replace(_ session: UISceneSession, with openSession: UISceneSession) {
        let application = UIApplication.shared
        application.activateSceneSession(for: UISceneSessionActivationRequest(session: openSession))
        application.requestSceneSessionDestruction(session, options: nil)
    }

    /// Settings change the window they were opened from, so without one (e.g. when macOS restores
    /// only the settings window) the main window is opened instead.
    func connectSettings(to windowScene: UIWindowScene) {
        guard let viewModel = AppMenu.shared.target?.viewModel else {
            replaceWithMainWindow(windowScene.session)
            return
        }
        self.viewModel = viewModel
        SettingsWindow.markAsSettings(windowScene.session)

        SettingsWindow.open(windowScene)
        windowScene.windowingBehaviors?.isMiniaturizable = false

        let window = SettingsUIWindow(windowScene: windowScene)
        self.window = window
        let state = showMacWindow(.settings, onConfirm: SettingsWindow.close) { state in
            SettingsWindowView(viewModel: viewModel)
                .environment(\.macWindowState, state)
        }
        state.onFittingHeightChange = { [weak window, weak state] height, opensWindow in
            guard let window, let state else { return }
            SettingsWindow.fit(window, to: height, opensWindow: opensWindow, state: state)
        }
        state.defaultButtonTint = viewModel.theme.button.primary.color.map(UIColor.init)
        window.onSheetChange = { [weak state] in state?.hasSheet = $0 }
    }

    func replaceWithMainWindow(_ session: UISceneSession) {
        SettingsWindow.markAsSettings(session)
        SettingsWindow.openMainWindow()
        UIApplication.shared.requestSceneSessionDestruction(session, options: nil)
    }
}

// MARK: - Links -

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
