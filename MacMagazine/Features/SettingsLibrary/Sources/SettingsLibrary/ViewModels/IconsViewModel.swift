import MacMagazineLibrary
import UIKit

@Observable
final class IconsViewModel {
    var icon: IconType = .normal
    var error = false
    var storage: Database?
    var dependencies = Dependencies.live

    struct Dependencies {
        var supportsAlternateIcons: @MainActor () -> Bool
        var currentAppIcon: @MainActor () -> String?
        var setAppIcon: @MainActor (String?) async throws -> Void

        static let live = Dependencies(
            supportsAlternateIcons: { UIApplication.shared.supportsAlternateIcons },
            currentAppIcon: { UIApplication.shared.alternateIconName },
            setAppIcon: { try await UIApplication.shared.setAlternateIconName($0) }
        )
    }
}

extension IconsViewModel {
    @MainActor
    func get() {
        icon = IconType(appIcon: dependencies.currentAppIcon())
    }

    @MainActor
    func change(_ icon: IconType) async {
        guard dependencies.supportsAlternateIcons() else {
            return
        }

        do {
            error = false
            try await dependencies.setAppIcon(icon.appIcon)
            storage?.update(appIcon: icon)
            self.icon = icon
        } catch {
            self.error = true
        }
    }
}
