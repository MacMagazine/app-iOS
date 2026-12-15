import LoggerLibrary
import Observation
import UserNotifications

public enum PushPermissionStatus: String, Codable {
    case notDetermined
    case authorized
    case denied
}

@MainActor
@Observable
public class PushNotification: NSObject, @unchecked Sendable {
    public static let shared: PushNotification = {
        let push = PushNotification()
#if os(iOS) || os(visionOS)
        push.configureDelegate()
#endif
        return push
    }()

    public var pendingNotificationURL: String?
    public var shouldReloadContent = false

    let logger: LoggerProtocol

    public override init() {
        self.logger = Logger(category: "MacMagazineV5")
        super.init()
    }

    public static var authorizationStatus: PushPermissionStatus {
        get async {
            switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
            case .notDetermined: .notDetermined
            case .denied: .denied
            case .authorized, .provisional, .ephemeral: .authorized
            @unknown default: .notDetermined
            }
        }
    }
}
