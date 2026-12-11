import Foundation
import LoggerLibrary
import UtilityLibrary

public extension PushNotification {
    @discardableResult
    static func subscribe(
        token: Data,
        bundleID: String?,
        deviceModel: String?,
        preference: PushPreference
    ) async -> Bool {
        guard let url = URL(string: "https://macmagazine.com.br/wp-json/mm-push/v1/ios/subscribe"),
              let bundleID else { return false }

        let tokenString = token.map { String(format: "%02x", $0) }.joined()
        let payload = PushNotificationSubscribePayload(
            token: tokenString,
            bundleId: bundleID,
            environment: Utils.pushEnvironment,
            appVersion: Bundle.build,
            osVersion: Utils.osVersion,
            deviceModel: deviceModel,
            language: Locale.preferredLanguages.first,
            notificationPreferences: preference
        )
        return await send(payload: payload, to: url)
    }

    @discardableResult
    static func unsubscribe(token: Data) async -> Bool {
        guard let url = URL(string: "https://macmagazine.com.br/wp-json/mm-push/v1/ios/unsubscribe") else {
            return false
        }

        let tokenString = token.map { String(format: "%02x", $0) }.joined()
        return await send(payload: PushNotificationUnsubscribePayload(token: tokenString), to: url)
    }

    static func trackNotificationClick(with tracking: [String: Any]?) {
        guard let url = URL(string: "https://macmagazine.com.br/wp-json/mm-push/v1/click") else { return }

        let payload = PushNotificationClickPayload(
            deviceId: tracking?["device_id"] as? Int,
            clickKey: tracking?["click_key"] as? String,
            pushId: tracking?["push_id"] as? Int
        )
        Task {
            _ = await send(payload: payload, to: url)
        }
    }

    private static func send(payload: Codable, to url: URL) async -> Bool {
        let encoder = JSONEncoder()
        encoder.keyEncodingStrategy = .convertToSnakeCase
        guard let postData = try? encoder.encode(payload) else { return false }

        let logger = Logger(category: "MacMagazineV5MMPush")
        logger.debug(String(data: postData, encoding: .utf8) ?? "")

        do {
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.allHTTPHeaderFields = [
                "accept": "application/json",
                "Content-Type": "application/json"
            ]
            request.httpBody = postData

            let (data, response) = try await URLSession.shared.data(for: request)
            logger.debug(String(data: data, encoding: .utf8) ?? "")
            return (response as? HTTPURLResponse).map { (200..<300).contains($0.statusCode) } ?? false
        } catch {
            logger.error(error.localizedDescription)
            return false
        }
    }
}
