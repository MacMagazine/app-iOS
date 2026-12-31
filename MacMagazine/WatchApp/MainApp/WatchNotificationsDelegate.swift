import Foundation
import MacMagazineLibrary
import UserNotifications
import WatchKit
import WidgetKit

final class WatchNotificationsDelegate: NSObject, WKApplicationDelegate {
    let logger = AppLogger(category: "MacMagazineV5")
    var viewModel: FeedMainViewModel? {
        didSet { deliverPendingLink() }
    }
    private var pendingLink: String?

    func applicationDidFinishLaunching() {
        if let documents = LogFile.directory {
            LogFile.trim(in: documents)
        }

        Task {
            let notificationCenter = UNUserNotificationCenter.current()
            notificationCenter.delegate = self

            let success = try? await notificationCenter.requestAuthorization(options: [.sound, .alert])
            guard success ?? false,
                  PushNotificationStore.token == nil else { return }

            await MainActor.run {
                WKApplication.shared().registerForRemoteNotifications()
            }
        }
    }

    func didRegisterForRemoteNotifications(withDeviceToken deviceToken: Data) {
        PushNotificationStore.set(token: deviceToken)
        Task {
            await PushNotification.subscribe(
                token: deviceToken,
                bundleID: Bundle.main.bundleIdentifier,
                deviceModel: WatchDeviceInfo.current.hardwareIdentifier,
                preference: .all
            )
        }
    }

    func didFailToRegisterForRemoteNotificationsWithError(_ error: any Error) {
        logger.error(error)
    }
}

extension WatchNotificationsDelegate: UNUserNotificationCenterDelegate {
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        logger.debug(response)
        handlePush(userInfo: response.notification.request.content.userInfo)
    }

    private func handlePush(userInfo: [AnyHashable: Any]) {
        logger.debug(userInfo)
        WidgetCenter.shared.reloadAllTimelines()

        guard let custom = userInfo["custom"] as? [String: Any],
              let additionalData = custom["a"] as? [String: Any],
              let url = additionalData["url"] as? String, !url.isEmpty
        else { return }

        Task { @MainActor in
            if let viewModel {
                viewModel.pendingPushLink = url
            } else {
                pendingLink = url
            }
        }
    }

    @MainActor
    private func deliverPendingLink() {
        guard let pendingLink, let viewModel else { return }
        viewModel.pendingPushLink = pendingLink
        self.pendingLink = nil
    }
}
