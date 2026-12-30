import FirebaseCore
import LoggerLibrary
import MacMagazineLibrary
import UIKit

final class AppDelegate: UIResponder, UIApplicationDelegate {
    let pushNotification = PushNotification.shared
    private var logger: LoggerProtocol = Logger(category: "MacMagazineV5")

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        if let documents = LogFile.directory {
            LogFile.trim(in: documents)
        }
        configureFirebaseIfAvailable()
        pushNotification.configureDelegate()

        if let launchOptions {
            logger.debug(launchOptions)
        }

        return true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: nil,
                                          sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

// MARK: - Menu -

extension AppDelegate {
    override func buildMenu(with builder: any UIMenuBuilder) {
        super.buildMenu(with: builder)
        guard ProcessInfo.processInfo.isiOSAppOnMac, builder.system == .main else { return }
        builder.remove(menu: .newItem)
    }
}

// MARK: - Analytics -

private extension AppDelegate {
    func configureFirebaseIfAvailable() {
        guard let plistPath = Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist"),
              FileManager.default.fileExists(atPath: plistPath) else {
            return
        }

        if let plistDict = NSDictionary(contentsOfFile: plistPath),
           let apiKey = plistDict["API_KEY"] as? String,
           apiKey.contains("YOUR_API_KEY_HERE") {
            return
        }

        FirebaseApp.configure()
    }
}

// MARK: - Push Notifications -

extension AppDelegate {
    func application(_ application: UIApplication,
                     didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data) {
        Task {
            await pushNotification.didRegisterForRemoteNotifications(with: deviceToken)
        }
    }

    func application(_ application: UIApplication,
                     didFailToRegisterForRemoteNotificationsWithError error: Error) {
        logger.error(error.localizedDescription)
    }

    func application(_ application: UIApplication,
                     didReceiveRemoteNotification userInfo: [AnyHashable: Any],
                     fetchCompletionHandler completionHandler: @escaping (UIBackgroundFetchResult) -> Void) {
        if userInfo["ck"] != nil {
            completionHandler(.newData)
            return
        }

        guard let aps = userInfo["aps"] as? [String: Any],
              let contentAvailable = aps["content-available"] as? Int,
              contentAvailable == 1 else {
            completionHandler(.noData)
            return
        }

        logger.debug(userInfo)
        NotificationCenter.default.post(name: Notification.Name("didReceivePushNotification"),
                                        object: userInfo)
        completionHandler(.newData)
    }
}
