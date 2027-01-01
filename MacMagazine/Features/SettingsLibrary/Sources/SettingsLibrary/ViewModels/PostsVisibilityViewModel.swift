import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import UIKit

@Observable
final class PostsVisibilityViewModel {
    var storage: Database?
    var models: [any PersistentModel.Type] = []
    var sessionState: SessionState?
    var dependencies = Dependencies.live

    struct Dependencies {
        var clearWebData: @MainActor (WebContentScope) async -> Void
        var pushAuthorization: @MainActor () async -> PushPermissionStatus
        var updatePushPreference: @MainActor (PushPreference) async -> Void
        var currentAppIcon: @MainActor () -> IconType
        var restoreDefaultAppIcon: @MainActor () async -> Void

        static let live = Dependencies(
            clearWebData: { await WebContentCache.clear($0) },
            pushAuthorization: { await PushNotification.authorizationStatus },
            updatePushPreference: { await PushNotification.updatePreference($0) },
            currentAppIcon: { IconType(appIcon: UIApplication.shared.alternateIconName) },
            restoreDefaultAppIcon: {
                guard UIApplication.shared.supportsAlternateIcons else { return }
                try? await UIApplication.shared.setAlternateIconName(IconType.normal.appIcon)
            }
        )
    }
}

extension PostsVisibilityViewModel {
    func set(
        storage: Database?,
        models: [any PersistentModel.Type],
        sessionState: SessionState? = nil,
        dependencies: Dependencies = .live
    ) {
        self.storage = storage
        self.models = models
        self.sessionState = sessionState
        self.dependencies = dependencies
    }
}

extension PostsVisibilityViewModel {
    @MainActor
    func flush(cache: Cache) async {
        await CacheMaintenance.clearImages()

        switch cache {
        case .clearLocal:
            await dependencies.clearWebData(.cache)
            keepFavoritesAndStatus()
        case .reset:
            await dependencies.clearWebData(.everything)
            cleanAll()
            await resetSettings()
        }

        sessionState?.resetFetchedContent()
        if cache == .reset {
            sessionState?.requestOnboardingRestart()
        }
    }
}

private extension PostsVisibilityViewModel {
    /// Deletes every persisted object of each registered model type (except `SettingsDB`).
    ///
    /// Fetches and deletes objects individually rather than using `ModelContext.delete(model:)`.
    /// The type-erased batch delete issues an `NSBatchDeleteRequest`, which CloudKit-backed
    /// stores don't mirror to iCloud - locally deleted rows silently resurrect on the next
    /// sync. Per-object deletes participate in persistent history like any other change, so
    /// CloudKit tombstones them correctly.
    @MainActor
    func cleanAll() {
        let ctx = storage?.sharedModelContainer.mainContext
        models.forEach {
            if ($0 as? SettingsDB.Type) == nil {
                deleteAll(of: $0, in: ctx)
            }
        }
    }

    @MainActor
    func deleteAll<T: PersistentModel>(of type: T.Type, in ctx: ModelContext?) {
        guard let ctx else { return }
        let descriptor = FetchDescriptor<T>()
        if let items = try? ctx.fetch(descriptor) {
            items.forEach { ctx.delete($0) }
            try? ctx.save()
        }
    }

    @MainActor
    func keepFavoritesAndStatus() {
        models.forEach {
            ($0 as? any ModelFavoritable.Type)?.deleteNonFavorites(using: storage?.sharedModelContainer.mainContext)
        }
    }

    @MainActor
    func resetSettings() async {
        let hadAlternativeIcon = dependencies.currentAppIcon() != .normal
        let preference = PushPreference(saved: nil, status: await dependencies.pushAuthorization())
        storage?.resetSettings(notification: preference.rawValue)
        await dependencies.updatePushPreference(preference)
        if hadAlternativeIcon {
            await dependencies.restoreDefaultAppIcon()
        }
    }
}
