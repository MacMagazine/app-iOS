#if os(iOS) || os(visionOS)
import UIKit
import UserNotifications

public extension PushNotification {
    static func updatePreference(_ preference: PushPreference) {
        PushNotificationStore.set(preference: preference)
        Task {
            await syncSelectedPreference()
        }
    }

    func syncSubscriptionState() async {
        configureDelegate()
        if await Self.authorizationStatus == .authorized {
            UIApplication.shared.registerForRemoteNotifications()
        }
        await Self.reconcileSubscription()
    }

    func didRegisterForRemoteNotifications(with token: Data) async {
        PushNotificationStore.set(token: token)
        await Self.reconcileSubscription()
    }

    func resetBadge() {
        PushNotificationStore.resetBadge()
    }

    func configureDelegate() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestAuthorization() async -> Bool {
        configureDelegate()
        let granted = try? await UNUserNotificationCenter.current()
            .requestAuthorization(options: [.alert, .sound, .badge])
        guard granted == true else { return false }
        UIApplication.shared.registerForRemoteNotifications()
        return true
    }

    private static func syncSelectedPreference() async {
        let status = await authorizationStatus
        let preference = PushNotificationStore.preference

        if preference != .none, status == .notDetermined {
            let granted = try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])
            if granted == true {
                UIApplication.shared.registerForRemoteNotifications()
            }
            return
        }

        await reconcileSubscription()
    }

    private static func reconcileSubscription() async {
        await PushNotificationReconciliationGate.run {
            await reconcileSubscriptionOnce()
        }
    }

    private static func reconcileSubscriptionOnce() async {
        let current = PushNotificationSubscriptionInput(
            token: PushNotificationStore.token,
            status: await authorizationStatus,
            preference: PushNotificationStore.preference
        )
        guard let token = current.token else { return }

        let action = PushNotificationSubscriptionPolicy.decision(
            current: current,
            lastSynced: PushNotificationStore.lastSyncedSubscription
        )
        let didSync: Bool

        switch action {
        case .subscribe:
            didSync = await subscribe(
                token: token,
                bundleID: Bundle.main.bundleIdentifier,
                deviceModel: Utils.hardwareIdentifier,
                preference: current.preference
            )

        case let .unsubscribe(token):
            didSync = await unsubscribe(token: token)

        case let .migrate(oldToken, newToken):
            let removedOldToken = await unsubscribe(token: oldToken)
            if removedOldToken {
                didSync = await subscribe(
                    token: newToken,
                    bundleID: Bundle.main.bundleIdentifier,
                    deviceModel: Utils.hardwareIdentifier,
                    preference: current.preference
                )
            } else {
                didSync = false
            }

        case .recordInactive:
            didSync = true

        case .noOp:
            return
        }

        if didSync {
            PushNotificationStore.set(lastSyncedSubscription: current)
        }
    }
}

@MainActor
private enum PushNotificationReconciliationGate {
    private static var isRunning = false
    private static var shouldRunAgain = false

    static func run(_ operation: @escaping @MainActor () async -> Void) async {
        guard !isRunning else {
            shouldRunAgain = true
            return
        }

        isRunning = true
        repeat {
            shouldRunAgain = false
            await operation()
        } while shouldRunAgain
        isRunning = false
    }
}

extension PushNotification: @MainActor UNUserNotificationCenterDelegate {
    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let userInfo = response.notification.request.content.userInfo
        logger.debug(userInfo)
        guard let custom = userInfo["custom"] as? [String: Any],
              let additionalData = custom["a"] as? [String: Any],
              let url = additionalData["url"] as? String,
              !url.isEmpty else {
            completionHandler()
            return
        }

        pendingNotificationURL = url
        shouldReloadContent = true
        Self.trackNotificationClick(with: userInfo["tracking"] as? [String: Any])
        completionHandler()
    }
}
#endif
