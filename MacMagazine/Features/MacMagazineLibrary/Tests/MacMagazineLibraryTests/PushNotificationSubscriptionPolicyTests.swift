import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("Push notification subscription policy")
struct PushNotificationSubscriptionPolicyTests {
    private let token = Data([0x01, 0x02, 0x03])
    private let replacementToken = Data([0x04, 0x05, 0x06])

    @Test("Subscribes when an authorized token has an active preference for the first time")
    func firstActiveStateSubscribes() {
        #expect(
            decision(status: .authorized, preference: .all, token: token, last: nil) == .subscribe
        )
    }

    @Test("Subscribes again when the active preference changes")
    func changedActivePreferenceSubscribes() {
        let previous = input(status: .authorized, preference: .all, token: token)

        #expect(
            decision(status: .authorized, preference: .featured, token: token, last: previous) == .subscribe
        )
    }

    @Test("Unsubscribes the previous token when permission or preference disables notifications")
    func activeToInactiveUnsubscribesPreviousToken() {
        let previous = input(status: .authorized, preference: .featured, token: token)

        #expect(
            decision(status: .denied, preference: .featured, token: token, last: previous) == .unsubscribe(token: token)
        )
        #expect(
            decision(status: .authorized, preference: .none, token: token, last: previous) == .unsubscribe(token: token)
        )
    }

    @Test("Migrates a subscription when APNs rotates the token")
    func tokenRotationMigratesSubscription() {
        let previous = input(status: .authorized, preference: .all, token: token)

        #expect(
            decision(status: .authorized, preference: .all, token: replacementToken, last: previous)
                == .migrate(oldToken: token, newToken: replacementToken)
        )
    }

    @Test("Does nothing when the effective active state has not changed")
    func unchangedActiveStateDoesNothing() {
        let previous = input(status: .authorized, preference: .all, token: token)

        #expect(
            decision(status: .authorized, preference: .all, token: token, last: previous) == .noOp
        )
    }

    @Test("Does not unsubscribe again when already inactive")
    func inactiveStateChangesDoNotRepeatUnsubscribe() {
        let previous = input(status: .denied, preference: .none, token: token)

        #expect(
            decision(status: .denied, preference: .featured, token: token, last: previous) == .noOp
        )
    }

    @Test("Defers when the APNs token is unavailable")
    func missingTokenDefers() {
        #expect(
            decision(status: .authorized, preference: .all, token: nil, last: nil) == .noOp
        )
    }

    @Test("Cleans up an unknown server state when a token exists but notifications are disabled")
    func unknownInactiveStateUnsubscribesOnce() {
        #expect(
            decision(status: .denied, preference: .all, token: token, last: nil) == .unsubscribe(token: token)
        )
    }

    private func input(
        status: PushPermissionStatus,
        preference: PushPreferences,
        token: Data?
    ) -> PushNotificationSubscriptionInput {
        PushNotificationSubscriptionInput(token: token, status: status, preference: preference)
    }

    private func decision(
        status: PushPermissionStatus,
        preference: PushPreferences,
        token: Data?,
        last: PushNotificationSubscriptionInput?
    ) -> PushNotificationSubscriptionDecision {
        PushNotificationSubscriptionPolicy.decision(
            current: input(status: status, preference: preference, token: token),
            lastSynced: last
        )
    }
}
