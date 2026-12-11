#if os(iOS) || os(visionOS)
import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("PushNotification UIKit Tests")
@MainActor
struct PushNotificationTests {
    private let token = Data([0x01, 0x02, 0x03])
    private let rotatedToken = Data([0x04, 0x05, 0x06])

    @Test("syncSubscriptionState configures delegate, registers for APNs, and subscribes when authorized")
    func syncSubscriptionStateAuthorizedSubscribes() async {
        let harness = Harness(status: .authorized, token: token, preference: .all)
        let sut = PushNotification()

        await sut.syncSubscriptionState(dependencies: harness.dependencies, gate: harness.gate)

        #expect(harness.configureDelegateCount == 1)
        #expect(harness.registerForRemoteNotificationsCount == 1)
        #expect(harness.subscribedCalls.count == 1)
        #expect(harness.subscribedCalls.first?.token == token)
        #expect(harness.subscribedCalls.first?.preference == .all)
        #expect(harness.lastSyncedSubscription?.token == token)
        #expect(harness.lastSyncedSubscription?.status == .authorized)
        #expect(harness.lastSyncedSubscription?.preference == .all)
    }

    @Test("syncSubscriptionState skips APNs registration and unsubscribes previous token when denied")
    func syncSubscriptionStateDeniedUnsubscribes() async {
        let harness = Harness(
            status: .denied,
            token: token,
            preference: .featured,
            lastSyncedSubscription: PushNotificationSubscriptionInput(
                token: token,
                status: .authorized,
                preference: .featured
            )
        )
        let sut = PushNotification()

        await sut.syncSubscriptionState(dependencies: harness.dependencies, gate: harness.gate)

        #expect(harness.configureDelegateCount == 1)
        #expect(harness.registerForRemoteNotificationsCount == 0)
        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.subscribedCalls.isEmpty)
        #expect(harness.lastSyncedSubscription?.status == .denied)
    }

    @Test("syncSubscriptionState does not register for APNs or sync when notDetermined without token")
    func syncSubscriptionStateNotDeterminedWithoutToken() async {
        let harness = Harness(status: .notDetermined, token: nil, preference: .all)
        let sut = PushNotification()

        await sut.syncSubscriptionState(dependencies: harness.dependencies, gate: harness.gate)

        #expect(harness.configureDelegateCount == 1)
        #expect(harness.registerForRemoteNotificationsCount == 0)
        #expect(harness.requestAuthorizationCount == 0)
        #expect(harness.subscribedCalls.isEmpty)
        #expect(harness.unsubscribedTokens.isEmpty)
    }

    @Test("didRegisterForRemoteNotifications stores token and subscribes")
    func didRegisterForRemoteNotificationsSubscribes() async {
        let harness = Harness(status: .authorized, token: nil, preference: .featured)
        let sut = PushNotification()

        await sut.didRegisterForRemoteNotifications(
            with: token,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.token == token)
        #expect(harness.subscribedCalls.count == 1)
        #expect(harness.subscribedCalls.first?.token == token)
        #expect(harness.subscribedCalls.first?.preference == .featured)
        #expect(harness.lastSyncedSubscription?.token == token)
    }

    @Test("didRegisterForRemoteNotifications migrates rotated token when old token unsubscribe succeeds")
    func didRegisterForRemoteNotificationsMigratesToken() async {
        let harness = Harness(
            status: .authorized,
            token: token,
            preference: .all,
            lastSyncedSubscription: PushNotificationSubscriptionInput(
                token: token,
                status: .authorized,
                preference: .all
            )
        )
        let sut = PushNotification()

        await sut.didRegisterForRemoteNotifications(
            with: rotatedToken,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.token == rotatedToken)
        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.subscribedCalls.count == 1)
        #expect(harness.subscribedCalls.first?.token == rotatedToken)
        #expect(harness.lastSyncedSubscription?.token == rotatedToken)
    }

    @Test("didRegisterForRemoteNotifications skips subscribing new token if old token unsubscribe fails")
    func didRegisterForRemoteNotificationsAbortsMigrationOnUnsubscribeFailure() async {
        let previous = PushNotificationSubscriptionInput(
            token: token,
            status: .authorized,
            preference: .all
        )
        let harness = Harness(
            status: .authorized,
            token: token,
            preference: .all,
            lastSyncedSubscription: previous,
            unsubscribeResult: false
        )
        let sut = PushNotification()

        await sut.didRegisterForRemoteNotifications(
            with: rotatedToken,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.subscribedCalls.isEmpty)
        #expect(harness.lastSyncedSubscription == previous)
    }

    @Test("migration records old token removal when subscribing the new token fails")
    func migrationRecordsOldTokenRemovalOnSubscribeFailure() async {
        let previous = PushNotificationSubscriptionInput(
            token: token,
            status: .authorized,
            preference: .all
        )
        let harness = Harness(
            status: .authorized,
            token: token,
            preference: .all,
            lastSyncedSubscription: previous,
            subscribeResult: false
        )
        let sut = PushNotification()

        await sut.didRegisterForRemoteNotifications(
            with: rotatedToken,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.subscribedCalls.map(\.token) == [rotatedToken])
        #expect(harness.lastSyncedSubscription?.token == token)
        #expect(harness.lastSyncedSubscription?.preference == PushPreference.none)

        await sut.syncSubscriptionState(dependencies: harness.dependencies, gate: harness.gate)

        #expect(harness.subscribedCalls.map(\.token) == [rotatedToken, rotatedToken])
    }

    @Test("requestAuthorization configures delegate and registers when granted")
    func requestAuthorizationGranted() async {
        let harness = Harness(status: .notDetermined, requestAuthorizationResult: true)
        let sut = PushNotification()

        let granted = await sut.requestAuthorization(dependencies: harness.dependencies)

        #expect(granted)
        #expect(harness.configureDelegateCount == 1)
        #expect(harness.requestAuthorizationCount == 1)
        #expect(harness.registerForRemoteNotificationsCount == 1)
    }

    @Test("requestAuthorization does not register for APNs when denied")
    func requestAuthorizationDenied() async {
        let harness = Harness(status: .notDetermined, requestAuthorizationResult: false)
        let sut = PushNotification()

        let granted = await sut.requestAuthorization(dependencies: harness.dependencies)

        #expect(granted == false)
        #expect(harness.configureDelegateCount == 1)
        #expect(harness.requestAuthorizationCount == 1)
        #expect(harness.registerForRemoteNotificationsCount == 0)
    }

    @Test("updatePreference prompts for authorization when notDetermined and preference is active")
    func updatePreferenceRequestsAuthorizationWhenNotDetermined() async {
        let harness = Harness(
            status: .notDetermined,
            requestAuthorizationResult: true,
            token: nil,
            preference: .none
        )

        await PushNotification.updatePreference(
            .featured,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.preference == .featured)
        #expect(harness.requestAuthorizationCount == 1)
        #expect(harness.registerForRemoteNotificationsCount == 1)
        #expect(harness.subscribedCalls.isEmpty)
    }

    @Test("updatePreference does not prompt for authorization when notDetermined and preference is none")
    func updatePreferenceSkipsAuthorizationForNone() async {
        let harness = Harness(
            status: .notDetermined,
            requestAuthorizationResult: true,
            token: nil,
            preference: .all
        )

        await PushNotification.updatePreference(
            .none,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.preference == .none)
        #expect(harness.requestAuthorizationCount == 0)
        #expect(harness.registerForRemoteNotificationsCount == 0)
    }

    @Test("updatePreference re-subscribes when authorized preference changes")
    func updatePreferenceResubscribesOnActiveChange() async {
        let harness = Harness(
            status: .authorized,
            token: token,
            preference: .all,
            lastSyncedSubscription: PushNotificationSubscriptionInput(
                token: token,
                status: .authorized,
                preference: .all
            )
        )

        await PushNotification.updatePreference(
            .featured,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.preference == .featured)
        #expect(harness.subscribedCalls.count == 1)
        #expect(harness.subscribedCalls.first?.preference == .featured)
        #expect(harness.lastSyncedSubscription?.preference == .featured)
    }

    @Test("updatePreference unsubscribes when authorized preference changes to none")
    func updatePreferenceUnsubscribesOnNone() async {
        let harness = Harness(
            status: .authorized,
            token: token,
            preference: .all,
            lastSyncedSubscription: PushNotificationSubscriptionInput(
                token: token,
                status: .authorized,
                preference: .all
            )
        )

        await PushNotification.updatePreference(
            .none,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.lastSyncedSubscription?.preference == PushPreference.none)
    }

    @Test("updatePreference does not save lastSyncedSubscription when subscribe fails")
    func updatePreferenceDoesNotSaveOnFailure() async {
        let previous = PushNotificationSubscriptionInput(
            token: token,
            status: .authorized,
            preference: .all
        )
        let harness = Harness(
            status: .authorized,
            token: token,
            preference: .all,
            lastSyncedSubscription: previous,
            subscribeResult: false
        )

        await PushNotification.updatePreference(
            .featured,
            dependencies: harness.dependencies,
            gate: harness.gate
        )

        #expect(harness.subscribedCalls.count == 1)
        #expect(harness.lastSyncedSubscription == previous)
    }

    @Test("reconciliation gate uses the latest preference after an in-flight request")
    func reconciliationGateUsesLatestPreference() async {
        let harness = Harness(status: .authorized, token: token, preference: .none)
        var continuationToResume: CheckedContinuation<Void, Never>?
        var dependencies = harness.dependencies
        dependencies.subscribe = { receivedToken, receivedPreference in
            harness.subscribedCalls.append((receivedToken, receivedPreference))
            if harness.subscribedCalls.count == 1 {
                await withCheckedContinuation { continuation in
                    continuationToResume = continuation
                }
            }
            return true
        }
        let firstTask = Task {
            await PushNotification.updatePreference(
                .all,
                dependencies: dependencies,
                gate: harness.gate
            )
        }
        await Task.yield()

        let intermediateTask = Task {
            await PushNotification.updatePreference(
                .featured,
                dependencies: dependencies,
                gate: harness.gate
            )
        }
        let latestTask = Task {
            await PushNotification.updatePreference(
                .none,
                dependencies: dependencies,
                gate: harness.gate
            )
        }
        await intermediateTask.value
        await latestTask.value
        continuationToResume?.resume()
        await firstTask.value

        #expect(harness.subscribedCalls.map(\.preference) == [.all])
        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.lastSyncedSubscription?.preference == PushPreference.none)
    }

    @Test("reconciliation gate coalesces concurrent runs and picks up updated token")
    func reconciliationGateCoalescesConcurrentRuns() async {
        let harness = Harness(status: .authorized, token: token, preference: .all)
        var continuationToResume: CheckedContinuation<Void, Never>?
        var subscribeAttempt = 0
        var dependencies = harness.dependencies
        dependencies.subscribe = { receivedToken, receivedPreference in
            subscribeAttempt += 1
            harness.subscribedCalls.append((receivedToken, receivedPreference))
            if subscribeAttempt == 1 {
                await withCheckedContinuation { continuation in
                    continuationToResume = continuation
                }
            }
            return true
        }

        let sut = PushNotification()
        let firstTask = Task {
            await sut.syncSubscriptionState(dependencies: dependencies, gate: harness.gate)
        }
        await Task.yield()

        let secondTask = Task {
            await sut.didRegisterForRemoteNotifications(
                with: rotatedToken,
                dependencies: dependencies,
                gate: harness.gate
            )
        }
        await Task.yield()

        continuationToResume?.resume()
        await firstTask.value
        await secondTask.value

        #expect(harness.subscribedCalls.count == 2)
        #expect(harness.subscribedCalls.map(\.token) == [token, rotatedToken])
        #expect(harness.unsubscribedTokens == [token])
        #expect(harness.lastSyncedSubscription?.token == rotatedToken)
    }

    @Test("handleNotificationResponse sets pendingNotificationURL, reload flag, and tracks click")
    func handleNotificationResponseValidPayload() {
        let sut = PushNotification()
        var trackedPayload: [String: Any]?
        let userInfo: [AnyHashable: Any] = [
            "custom": ["a": ["url": "https://macmagazine.com.br/post/123"]],
            "tracking": ["push_id": 42, "click_key": "abc"]
        ]

        sut.handleNotificationResponse(userInfo: userInfo) { tracking in
            trackedPayload = tracking
        }

        #expect(sut.pendingNotificationURL == "https://macmagazine.com.br/post/123")
        #expect(sut.shouldReloadContent)
        #expect(trackedPayload?["push_id"] as? Int == 42)
        #expect(trackedPayload?["click_key"] as? String == "abc")
    }

    @Test("handleNotificationResponse ignores payloads without a non-empty URL")
    func handleNotificationResponseInvalidPayloads() {
        let sut = PushNotification()
        var trackCalled = false

        sut.handleNotificationResponse(userInfo: ["custom": ["a": ["url": ""]]]) { _ in
            trackCalled = true
        }
        sut.handleNotificationResponse(userInfo: ["custom": [:]]) { _ in
            trackCalled = true
        }

        #expect(sut.pendingNotificationURL == nil)
        #expect(sut.shouldReloadContent == false)
        #expect(trackCalled == false)
    }
}

@MainActor
private final class Harness {
    var status: PushPermissionStatus
    var requestAuthorizationResult: Bool
    var token: Data?
    var preference: PushPreference
    var lastSyncedSubscription: PushNotificationSubscriptionInput?
    var subscribeResult: Bool
    var unsubscribeResult: Bool

    var configureDelegateCount = 0
    var requestAuthorizationCount = 0
    var registerForRemoteNotificationsCount = 0
    var subscribedCalls: [(token: Data, preference: PushPreference)] = []
    var unsubscribedTokens: [Data] = []

    let gate = PushNotificationReconciliationGate()

    init(
        status: PushPermissionStatus,
        requestAuthorizationResult: Bool = true,
        token: Data? = nil,
        preference: PushPreference = .all,
        lastSyncedSubscription: PushNotificationSubscriptionInput? = nil,
        subscribeResult: Bool = true,
        unsubscribeResult: Bool = true
    ) {
        self.status = status
        self.requestAuthorizationResult = requestAuthorizationResult
        self.token = token
        self.preference = preference
        self.lastSyncedSubscription = lastSyncedSubscription
        self.subscribeResult = subscribeResult
        self.unsubscribeResult = unsubscribeResult
    }

    var dependencies: PushNotificationDependencies {
        PushNotificationDependencies(
            authorizationStatus: { self.status },
            requestAuthorization: {
                self.requestAuthorizationCount += 1
                return self.requestAuthorizationResult
            },
            registerForRemoteNotifications: {
                self.registerForRemoteNotificationsCount += 1
            },
            configureDelegate: { _ in
                self.configureDelegateCount += 1
            },
            token: { self.token },
            setToken: { self.token = $0 },
            preference: { self.preference },
            setPreference: { self.preference = $0 },
            lastSyncedSubscription: { self.lastSyncedSubscription },
            setLastSyncedSubscription: { self.lastSyncedSubscription = $0 },
            subscribe: { token, preference in
                self.subscribedCalls.append((token, preference))
                return self.subscribeResult
            },
            unsubscribe: { token in
                self.unsubscribedTokens.append(token)
                return self.unsubscribeResult
            }
        )
    }
}
#endif
