#if os(iOS) || os(visionOS)
import UIKit
import UserNotifications

@MainActor
struct PushNotificationDependencies {
    var authorizationStatus: @MainActor () async -> PushPermissionStatus
    var requestAuthorization: @MainActor () async -> Bool
    var registerForRemoteNotifications: @MainActor () -> Void
    var configureDelegate: @MainActor (UNUserNotificationCenterDelegate) -> Void
    var token: @MainActor () -> Data?
    var setToken: @MainActor (Data) -> Void
    var preference: @MainActor () -> PushPreference
    var setPreference: @MainActor (PushPreference) -> Void
    var lastSyncedSubscription: @MainActor () -> PushNotificationSubscriptionInput?
    var setLastSyncedSubscription: @MainActor (PushNotificationSubscriptionInput) -> Void
    var subscribe: @MainActor (_ token: Data, _ preference: PushPreference) async -> Bool
    var unsubscribe: @MainActor (_ token: Data) async -> Bool

    static let live = PushNotificationDependencies(
        authorizationStatus: { await PushNotification.authorizationStatus },
        requestAuthorization: {
            (try? await UNUserNotificationCenter.current()
                .requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        },
        registerForRemoteNotifications: {
            UIApplication.shared.registerForRemoteNotifications()
        },
        configureDelegate: { delegate in
            UNUserNotificationCenter.current().delegate = delegate
        },
        token: { PushNotificationStore.token },
        setToken: { PushNotificationStore.set(token: $0) },
        preference: { PushNotificationStore.preference },
        setPreference: { PushNotificationStore.set(preference: $0) },
        lastSyncedSubscription: { PushNotificationStore.lastSyncedSubscription },
        setLastSyncedSubscription: { PushNotificationStore.set(lastSyncedSubscription: $0) },
        subscribe: { token, preference in
            await PushNotification.subscribe(
                token: token,
                bundleID: Bundle.main.bundleIdentifier,
                deviceModel: Utils.hardwareIdentifier,
                preference: preference
            )
        },
        unsubscribe: { token in
            await PushNotification.unsubscribe(token: token)
        }
    )
}

public extension PushNotification {
    static func updatePreference(_ preference: PushPreference) async {
        await updatePreference(preference, dependencies: .live, gate: .shared)
    }

    func syncSubscriptionState() async {
        await syncSubscriptionState(dependencies: .live, gate: .shared)
    }

    func didRegisterForRemoteNotifications(with token: Data) async {
        await didRegisterForRemoteNotifications(with: token, dependencies: .live, gate: .shared)
    }

    func resetBadge() {
        PushNotificationStore.resetBadge()
    }

    func configureDelegate() {
        UNUserNotificationCenter.current().delegate = self
    }

    func requestAuthorization() async -> Bool {
        await requestAuthorization(dependencies: .live)
    }
}

extension PushNotification {
    static func updatePreference(
        _ preference: PushPreference,
        dependencies: PushNotificationDependencies,
        gate: PushNotificationReconciliationGate = .shared
    ) async {
        dependencies.setPreference(preference)
        await Self.reconcileSubscription(
            dependencies: dependencies,
            gate: gate,
            requestAuthorization: true
        )
    }

    func syncSubscriptionState(
        dependencies: PushNotificationDependencies,
        gate: PushNotificationReconciliationGate = .shared
    ) async {
        dependencies.configureDelegate(self)
        if await dependencies.authorizationStatus() == .authorized {
            dependencies.registerForRemoteNotifications()
        }
        await Self.reconcileSubscription(dependencies: dependencies, gate: gate)
    }

    func didRegisterForRemoteNotifications(
        with token: Data,
        dependencies: PushNotificationDependencies,
        gate: PushNotificationReconciliationGate = .shared
    ) async {
        dependencies.setToken(token)
        await Self.reconcileSubscription(dependencies: dependencies, gate: gate)
    }

    func requestAuthorization(dependencies: PushNotificationDependencies) async -> Bool {
        dependencies.configureDelegate(self)
        let granted = await dependencies.requestAuthorization()
        guard granted else { return false }
        dependencies.registerForRemoteNotifications()
        return true
    }

    func handleNotificationResponse(
        userInfo: [AnyHashable: Any],
        trackClick: @MainActor ([String: Any]?) -> Void = PushNotification.trackNotificationClick(with:)
    ) {
        logger.debug(userInfo)
        guard let custom = userInfo["custom"] as? [String: Any],
              let additionalData = custom["a"] as? [String: Any],
              let url = additionalData["url"] as? String,
              !url.isEmpty else {
            return
        }

        pendingNotificationURL = url
        shouldReloadContent = true
        trackClick(userInfo["tracking"] as? [String: Any])
    }
}

private extension PushNotification {
    static func reconcileSubscription(
        dependencies: PushNotificationDependencies,
        gate: PushNotificationReconciliationGate,
        requestAuthorization: Bool = false
    ) async {
        await gate.run(requestAuthorization: requestAuthorization) { shouldRequestAuthorization in
            await reconcileSubscriptionOnce(
                dependencies: dependencies,
                requestAuthorization: shouldRequestAuthorization
            )
        }
    }

    static func reconcileSubscriptionOnce(
        dependencies: PushNotificationDependencies,
        requestAuthorization: Bool
    ) async {
        var current = PushNotificationSubscriptionInput(
            token: dependencies.token(),
            status: await dependencies.authorizationStatus(),
            preference: dependencies.preference()
        )

        if requestAuthorization, current.preference != .none, current.status == .notDetermined {
            let granted = await dependencies.requestAuthorization()
            if granted {
                dependencies.registerForRemoteNotifications()
            }
            current = PushNotificationSubscriptionInput(
                token: dependencies.token(),
                status: await dependencies.authorizationStatus(),
                preference: dependencies.preference()
            )
        }

        guard let token = current.token else { return }

        let action = PushNotificationSubscriptionPolicy.decision(
            current: current,
            lastSynced: dependencies.lastSyncedSubscription()
        )
        let didSync: Bool

        switch action {
        case .subscribe:
            didSync = await dependencies.subscribe(token, current.preference)

        case let .unsubscribe(token):
            didSync = await dependencies.unsubscribe(token)

        case let .migrate(oldToken, newToken):
            let removedOldToken = await dependencies.unsubscribe(oldToken)
            if removedOldToken {
                dependencies.setLastSyncedSubscription(
                    PushNotificationSubscriptionInput(
                        token: oldToken,
                        status: .denied,
                        preference: .none
                    )
                )
                didSync = await dependencies.subscribe(newToken, current.preference)
            } else {
                didSync = false
            }

        case .recordInactive:
            didSync = true

        case .noOp:
            return
        }

        if didSync {
            dependencies.setLastSyncedSubscription(current)
        }
    }
}

@MainActor
final class PushNotificationReconciliationGate {
    static let shared = PushNotificationReconciliationGate()

    private var isRunning = false
    private var shouldRunAgain = false
    private var pendingAuthorizationRequest = false

    func run(
        requestAuthorization: Bool,
        operation: @escaping @MainActor (Bool) async -> Void
    ) async {
        guard !isRunning else {
            shouldRunAgain = true
            pendingAuthorizationRequest = pendingAuthorizationRequest || requestAuthorization
            return
        }

        isRunning = true
        var shouldRequestAuthorization = requestAuthorization
        repeat {
            shouldRunAgain = false
            let requestAuthorizationThisRun = shouldRequestAuthorization || pendingAuthorizationRequest
            pendingAuthorizationRequest = false
            await operation(requestAuthorizationThisRun)
            shouldRequestAuthorization = pendingAuthorizationRequest
        } while shouldRunAgain
        isRunning = false
    }
}

extension PushNotification: @MainActor UNUserNotificationCenterDelegate {
    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse
    ) async {
        handleNotificationResponse(userInfo: response.notification.request.content.userInfo)
    }
}
#endif
