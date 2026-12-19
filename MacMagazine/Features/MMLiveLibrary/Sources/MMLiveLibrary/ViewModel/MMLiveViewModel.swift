import Foundation
import MacMagazineLibrary
import NetworkLibrary
import StorageLibrary

@MainActor
public class MMLiveViewModel {
    let storage: Storage
    let networkService: NetworkService
    let hours24: TimeInterval = 86400 // 24 hours

    private var injectedPushNotification: PushNotificationProtocol?

    var pushNotification: PushNotificationProtocol {
        injectedPushNotification ?? PushNotification.shared
    }

    public init(
        network: Network? = nil,
        storage: Storage? = nil,
    ) {
        self.storage = storage ?? DefaultStorage("MMLive", clean: false)
        self.networkService = NetworkService(network: network)
    }

    public func isLive() async -> Bool {
        guard let event = storage.get(),
              let lastChecked = event.lastChecked,
              Date() > lastChecked.addingTimeInterval(hours24) else {
            guard let event = try? await fetch() else { return false }
            pushNotification.setLocalNotification(for: event)
            return isLive(event: event)
        }
        return isLive(event: event)
    }

    func set(pushNotification: PushNotificationProtocol) {
        injectedPushNotification = pushNotification
    }
}

private extension MMLiveViewModel {
    func isLive(event: MMLive) -> Bool {
        var event = event
        event.lastChecked = Date()
        storage.save(event: event)
        return Date() > event.inicio && Date() < event.fim
    }
}

private extension MMLiveViewModel {
    func fetch() async throws -> MMLive {
        do {
            let data = try await networkService.fetch()

            let decoder = JSONDecoder()
            decoder.dateDecodingStrategy = .secondsSince1970

            return try decoder.decode(MMLive.self, from: data)

        } catch {
            throw error
        }
    }
}
