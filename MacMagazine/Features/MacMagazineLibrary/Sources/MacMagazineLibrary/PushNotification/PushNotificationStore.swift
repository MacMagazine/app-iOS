import Foundation
import UserNotifications

public enum PushNotificationStore {
    private static let suiteName = "group.com.brit.macmagazine.onesignal.push"
    private static let badgeCountKey = "notification_badge_count"
    private static let tokenKey = "notification_token"
    private static let preferenceKey = "notification_preference"
    private static let validationKey = "notification_validation"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: suiteName) ?? .standard
    }
}

// MARK: - Badge -

extension PushNotificationStore {
    public static func incrementBadgeCount() -> NSNumber {
        let nextCount = ((defaults.object(forKey: badgeCountKey) as? Int) ?? 0) + 1
        defaults.set(nextCount, forKey: badgeCountKey)
        return NSNumber(value: nextCount)
    }

    public static func resetBadge() {
        defaults.set(0, forKey: badgeCountKey)
#if os(iOS) || os(visionOS)
        UNUserNotificationCenter.current().setBadgeCount(0)
#endif
    }
}

// MARK: - Preferences -

extension PushNotificationStore {
    public static var preference: PushPreference {
        guard let status = defaults.object(forKey: preferenceKey) as? String else {
            return .all
        }
        return PushPreference(rawValue: status) ?? .all
    }

    public static func set(preference: PushPreference) {
        defaults.set(preference.rawValue, forKey: preferenceKey)
    }

    static var lastSyncedSubscription: PushNotificationSubscriptionInput? {
        guard let data = defaults.object(forKey: validationKey) as? Data else { return nil }
        return try? JSONDecoder().decode(PushNotificationSubscriptionInput.self, from: data)
    }

    static func set(lastSyncedSubscription: PushNotificationSubscriptionInput) {
        guard let data = try? JSONEncoder().encode(lastSyncedSubscription) else { return }
        defaults.set(data, forKey: validationKey)
    }
}

// MARK: - Token -

extension PushNotificationStore {
    public static var token: Data? {
        defaults.object(forKey: tokenKey) as? Data
    }

    public static func set(token: Data) {
        defaults.set(token, forKey: tokenKey)
    }
}
