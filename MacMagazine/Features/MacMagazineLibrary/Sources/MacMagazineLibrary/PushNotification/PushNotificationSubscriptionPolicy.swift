import Foundation

struct PushNotificationSubscriptionInput: Codable, Equatable {
    let token: Data?
    let status: PushPermissionStatus
    let preference: PushPreferences
}

enum PushNotificationSubscriptionDecision: Equatable {
    case subscribe
    case unsubscribe(token: Data)
    case migrate(oldToken: Data, newToken: Data)
    case recordInactive
    case noOp
}

enum PushNotificationSubscriptionPolicy {
    private enum EffectiveState: Equatable {
        case active(token: Data, preference: PushPreferences)
        case inactive(token: Data)
    }

    static func decision(
        current: PushNotificationSubscriptionInput,
        lastSynced: PushNotificationSubscriptionInput?
    ) -> PushNotificationSubscriptionDecision {
        guard let currentState = effectiveState(for: current) else { return .noOp }
        let previousState = lastSynced.flatMap(effectiveState(for:))
        guard currentState != previousState else { return .noOp }

        switch currentState {
        case let .active(token, _):
            if case let .active(previousToken, _) = previousState, previousToken != token {
                return .migrate(oldToken: previousToken, newToken: token)
            }
            return .subscribe
        case let .inactive(token):
            if case let .active(previousToken, _) = previousState {
                return .unsubscribe(token: previousToken)
            }
            return previousState == nil ? .unsubscribe(token: token) : .recordInactive
        }
    }

    private static func effectiveState(for input: PushNotificationSubscriptionInput) -> EffectiveState? {
        guard let token = input.token else { return nil }

        if input.status == .authorized, input.preference != .none {
            return .active(token: token, preference: input.preference)
        }
        return .inactive(token: token)
    }
}
