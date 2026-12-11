import Foundation
import MacMagazineLibrary
import StorageLibrary

@MainActor
@Observable
final class PushOptionsViewModel {
    var type: PushPreferences = .all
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
        if isDenied {
            type = .none
        } else {
            type = PushPreferences(rawValue: storage?.settings?.notification ?? "") ?? .all
        }
    }

    func change(_ type: PushPreferences) async {
        storage?.update(notification: type.rawValue)
        PushNotification.tag(with: type)
    }
}
