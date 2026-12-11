import Foundation
import StorageLibrary
import UserNotifications

public enum PushNotificationStore {
    private static let suiteName = "group.com.brit.macmagazine.onesignal.push"
    private static let badgeCountKey = "notification_badge_count"
    private static let tokenKey = "notification_token"
    private static let preferenceKey = "notification_preference"
    private static let validationKey = "notification_validation"

    private static var storage: Storage {
        DefaultStorage(suiteName, clean: false)
    }
}

// MARK: - Badge -

extension PushNotificationStore {
    public static func incrementBadgeCount() -> NSNumber {
        let nextCount = ((storage.get(key: badgeCountKey) as? Int) ?? 0) + 1
        storage.save(object: nextCount, key: badgeCountKey)
        return NSNumber(value: nextCount)
    }

    public static func resetBadge() {
        storage.save(object: 0, key: badgeCountKey)
#if os(iOS) || os(visionOS)
        UNUserNotificationCenter.current().setBadgeCount(0)
#endif
    }
}

// MARK: - Preferences -

extension PushNotificationStore {
    public static var preference: PushPreference {
        guard let status = storage.get(key: preferenceKey) as? String else {
            return .all
        }
        return PushPreference(rawValue: status) ?? .all
    }

    public static func set(preference: PushPreference) {
        storage.save(object: preference.rawValue, key: preferenceKey)
    }

    static var lastSyncedSubscription: PushNotificationSubscriptionInput? {
        guard let data = storage.get(key: validationKey) as? Data else { return nil }
        return try? JSONDecoder().decode(PushNotificationSubscriptionInput.self, from: data)
    }

    static func set(lastSyncedSubscription: PushNotificationSubscriptionInput) {
        guard let data = try? JSONEncoder().encode(lastSyncedSubscription) else { return }
        storage.save(object: data, key: validationKey)
    }
}

// MARK: - Token -

extension PushNotificationStore {
    public static var token: Data? {
        storage.get(key: tokenKey) as? Data
    }

    public static func set(token: Data) {
        storage.save(object: token, key: tokenKey)
    }
}
