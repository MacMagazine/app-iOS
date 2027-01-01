import Foundation
import MacMagazineLibrary

@MainActor
public class MMLiveViewModel {
    private let defaults: UserDefaults
    private let client: HTTPClient

    private var injectedPushNotification: PushNotificationProtocol?

    var pushNotification: PushNotificationProtocol {
        injectedPushNotification ?? PushNotification.shared
    }

    public init(
        client: HTTPClient = .live,
        defaults: UserDefaults? = nil
    ) {
        self.defaults = defaults ?? UserDefaults(suiteName: "MMLive") ?? .standard
        self.client = client
    }

    /// The saved event is only for when the site doesn't answer.
    public func isLive() async -> Bool {
        if let event = try? await fetch() {
            pushNotification.setLocalNotification(for: event)
            defaults.save(event: event)
            return isLive(event: event)
        }
        return defaults.savedEvent().map(isLive(event:)) ?? false
    }

    func set(pushNotification: PushNotificationProtocol) {
        injectedPushNotification = pushNotification
    }
}

private extension MMLiveViewModel {
    func isLive(event: MMLive) -> Bool {
        let now = Date()
        return now > event.inicio && now < event.fim
    }
}

private extension MMLiveViewModel {
    func fetch() async throws -> MMLive {
        let data = try await client.get(.mmLive)

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .secondsSince1970

        return try decoder.decode(MMLive.self, from: data)
    }
}
