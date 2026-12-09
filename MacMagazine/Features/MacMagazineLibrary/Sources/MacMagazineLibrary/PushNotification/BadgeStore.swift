import Foundation
import UserNotifications

public enum BadgeStore {
    private static let suiteName = "group.com.brit.macmagazine.onesignal.push"
    private static let countKey = "notification_badge_count"

    public static var nextValidBadge: NSNumber {
        guard let defaults = UserDefaults(suiteName: suiteName) else {
            return 1
        }
        let nextCount = defaults.integer(forKey: countKey) + 1
        defaults.set(nextCount, forKey: countKey)
        return NSNumber(value: nextCount)
    }

    public static func resetBadge() {
        UNUserNotificationCenter.current().getDeliveredNotifications { result in
            UserDefaults(suiteName: suiteName)?.set(result.count, forKey: countKey)
#if os(iOS) || os(visionOS)
            UNUserNotificationCenter.current().setBadgeCount(result.count)
#endif
        }
    }
}
