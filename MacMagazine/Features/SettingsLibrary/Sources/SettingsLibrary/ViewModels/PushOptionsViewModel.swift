import Foundation
import MacMagazineLibrary
import StorageLibrary

@MainActor
@Observable
final class PushOptionsViewModel {
    var type: PushPreference = .all
    var storage: Database?
    var isDenied = false
    var status: PushPermissionStatus {
        get async {
            await PushNotification.authorizationStatus
        }
    }
}

extension PushOptionsViewModel {
    func get() async {
        isDenied = await status == .denied
        type = PushPreference(rawValue: storage?.settings?.notification ?? "") ?? .all
    }

    func change(_ type: PushPreference) async {
        storage?.update(notification: type.rawValue)
        await PushNotification.updatePreference(type)
    }
}
