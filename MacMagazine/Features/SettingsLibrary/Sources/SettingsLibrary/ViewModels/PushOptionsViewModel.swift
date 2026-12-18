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
        isDenied = await authorizationStatus() == .denied
        if isDenied {
            type = .none
        } else {
            type = PushPreference(rawValue: storage?.settings?.notification ?? "") ?? .all
        }
    }

    func change(_ type: PushPreference) async {
        storage?.update(notification: type.rawValue)
        await PushNotification.updatePreference(type)
    }
}
