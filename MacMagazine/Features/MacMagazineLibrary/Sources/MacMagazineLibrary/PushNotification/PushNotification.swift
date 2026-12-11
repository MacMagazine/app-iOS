import Foundation
import LoggerLibrary
import Observation
import StorageLibrary
import UserNotifications
import UtilityLibrary

public enum PushPermissionStatus: Equatable {
    case notDetermined
    case authorized
    case denied
}

@MainActor
@Observable
public class PushNotification: NSObject, @unchecked Sendable {
    public var newContentAvailable: String?
    public var shouldReloadContent = false
    private let logger: LoggerProtocol

    public override init() {
        self.logger = Logger(category: "MacMagazineV5")
    }
}

public extension PushNotification {
    @MainActor
    static var authorizationStatus: PushPermissionStatus {
        get async {
            switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
            case .notDetermined: .notDetermined
            case .denied: .denied
            case .authorized,
                    .provisional,
                    .ephemeral: .authorized
            @unknown default: .notDetermined
            }
        }
    }
}

public extension PushNotification {
    static func subscribe(
        with token: Data,
        bundleID: String?,
        deviceModel: String?,
        preference: PushPreferences
    ) {
        guard let url = URL(string: "https://macmagazine.com.br/wp-json/mm-push/v1/ios/subscribe"),
              let bundleID else { return }

        PushNotificationDefinition.token = token
        let token = token.reduce("") { $0 + String(format: "%02x", $1) }

        let payload = PushNotificationSubscribePayload(
            token: token,
            bundleId: bundleID,
            environment: Utils.pushEnvironment,
            appVersion: Bundle.build,
            osVersion: Utils.osVersion,
            deviceModel: deviceModel,
            language: Locale.preferredLanguages.first,
            notificationPreferences: preference
        )

        Self.send(payload: payload, to: url)
    }

    static func unsubscribe(with token: Data) {
        guard let url = URL(string: "https://macmagazine.com.br/wp-json/mm-push/v1/ios/unsubscribe") else { return }
        let token = token.reduce("") { $0 + String(format: "%02x", $1) }
        let payload = PushNotificationUnsubscribePayload(token: token)
        Self.send(payload: payload, to: url)
    }

    static func track(with tracking: [String: Any]?) {
        guard let url = URL(string: "https://macmagazine.com.br/wp-json/mm-push/v1/click") else { return }

        let payload = PushNotificationClickPayload(
            deviceId: tracking?["device_id"] as? Int,
            clickKey: tracking?["click_key"] as? String,
            pushId: tracking?["push_id"] as? Int
        )

        Self.send(payload: payload, to: url)
    }

    private static func send(payload: Codable, to url: URL) {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        guard let postData = try? encoder.encode(payload) else { return }

        let logger = Logger(category: "MacMagazineV5")
        logger.debug(String(data: postData, encoding: .utf8) ?? "")

        let headers = ["accept": "application/json",
                       "Content-Type": "application/json"]

        Task {
            do {
                var request = URLRequest(url: url)
                request.httpMethod = "POST"
                request.allHTTPHeaderFields = headers
                request.httpBody = postData

                let (data, _) = try await URLSession.shared.data(for: request)
                logger.debug(String(data: data, encoding: .utf8) ?? "")
            } catch {
                logger.error(error.localizedDescription)
            }
        }
    }
}

@MainActor
public enum PushNotificationDefinition {
    public static var token: Data? {
        get {
            return DefaultStorage().get(key: "token") as? Data
        }
        set {
            guard let token = newValue else { return }
            DefaultStorage().save(object: token, key: "token")
        }
    }
}

#if os(iOS) || os(visionOS)
#if canImport(UIKit)
import UIKit

public extension PushNotification {
    static func tag(with preference: PushPreferences) {
        guard let token = PushNotificationDefinition.token else { return }
        if preference == .none {
            PushNotification.unsubscribe(with: token)

        } else {
            PushNotification.subscribe(
                with: token,
                bundleID: Bundle.main.bundleIdentifier,
                deviceModel: Utils.hardwareIdentifier,
                preference: preference
            )
        }
    }

    func resetBadge() {
        BadgeStore.resetBadge()
    }

    @MainActor
    func initialize() {
        UNUserNotificationCenter.current().delegate = self
    }

    @MainActor
    func setup() async -> Bool {
        initialize()

        let center = UNUserNotificationCenter.current()
        let granted = try? await center.requestAuthorization(options: [.alert, .sound, .badge])

        guard let granted, granted else {
            return false
        }

        UIApplication.shared.registerForRemoteNotifications()
        return true
    }
}

extension PushNotification: @MainActor UNUserNotificationCenterDelegate {
    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       willPresent notification: UNNotification,
                                       withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }

    public func userNotificationCenter(_ center: UNUserNotificationCenter,
                                       didReceive response: UNNotificationResponse,
                                       withCompletionHandler completionHandler: @escaping () -> Void) {
        let userInfo = response.notification.request.content.userInfo
        logger.debug(userInfo)
        guard let custom = userInfo["custom"] as? [String: Any],
              let additionalData = custom["a"] as? [String: Any],
              let url = additionalData["url"] as? String,
              !url.isEmpty else {
            completionHandler()
            return
        }

        newContentAvailable = url
        shouldReloadContent = true

        Self.track(with: userInfo["tracking"] as? [String: Any])

        completionHandler()
    }
}
#endif
#endif
