import Foundation

public enum PushPreferences: String, Codable {
    case featured = "featured_posts"
    case all = "all_posts"
    case none = "none"

    public func accessibilityText(selected: Bool) -> String {
        switch self {
        case .all: "Receber notificações para todos os posts.\(selected ? " Selecionado." : "")"
        case .featured: "Receber notificações somente para posts em destaque.\(selected ? " Selecionado." : "")"
        case .none: "Não receber nenhuma notificações.\(selected ? " Selecionado." : "")"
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
    let notificationPreferences: PushPreferences
}

struct PushNotificationUnsubscribePayload: Codable {
    let token: String
}

struct PushNotificationClickPayload: Codable {
    let deviceId: Int?
    let clickKey: String?
    let pushId: Int?
}
