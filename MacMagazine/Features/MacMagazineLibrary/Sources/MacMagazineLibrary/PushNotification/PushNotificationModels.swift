import Foundation

public enum PushPreference: String, Codable {
    case featured = "featured_posts"
    case all = "all_posts"
    case none = "none"

    /// The preference in effect: a permission denied in iOS wins over the saved choice.
    public init(saved: String?, status: PushPermissionStatus) {
        self = status == .denied ? .none : saved.flatMap(PushPreference.init(rawValue:)) ?? .all
    }

    public var accessibilityText: String {
        switch self {
        case .all: "Receber notificações para todos os posts."
        case .featured: "Receber notificações somente para posts em destaque."
        case .none: "Não receber nenhuma notificação."
        }
    }
}

struct PushNotificationSubscribePayload: Codable {
    enum PushEnvironment: String, Codable {
        case production
        case sandbox
    }

    let token: String
    let bundleId: String
    let environment: PushEnvironment
    let appVersion: String?
    let osVersion: String?
    let deviceModel: String?
    let language: String?
    let notificationPreferences: PushPreference
}

struct PushNotificationUnsubscribePayload: Codable {
    let token: String
}

struct PushNotificationClickPayload: Codable {
    let deviceId: Int?
    let clickKey: String?
    let pushId: Int?
}
