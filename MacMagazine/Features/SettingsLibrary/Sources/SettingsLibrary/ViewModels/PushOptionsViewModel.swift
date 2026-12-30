import Foundation
import MacMagazineLibrary
import StorageLibrary

@MainActor
@Observable
final class PushOptionsViewModel {
    var type: PushPreference = .all
    var storage: Database?
    var isDenied = false

    private let authorizationStatus: @MainActor () async -> PushPermissionStatus

    init(authorizationStatus: @escaping @MainActor () async -> PushPermissionStatus = { await PushNotification.authorizationStatus }) {
        self.authorizationStatus = authorizationStatus
    }
}

extension PushOptionsViewModel {
    func get() async {
        let status = await authorizationStatus()
        isDenied = status == .denied
        type = PushPreference(saved: storage?.settings?.notification, status: status)
    }

    func change(_ type: PushPreference) async {
        storage?.update(notification: type.rawValue)
        await PushNotification.updatePreference(type)
    }
}
