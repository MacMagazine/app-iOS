import Foundation
import MacMagazineLibrary
import StorageLibrary
import SwiftData

// MARK: - User options -

extension Database {
    @MainActor
    var settings: SettingsDB? {
        let settings = fetch(SettingsDB.self)
        if settings.count > 1 {
            for index in 1..<settings.count {
                context.delete(settings[index])
            }
        }
        return settings.first
    }

    @MainActor
    func update(mode: ColorScheme) {
        if let item = settings {
            item.mode = mode
            item.modifiedAt = Date()
        } else {
            context.insert(SettingsDB(mode: mode))
        }
        try? context.save()
    }

    @MainActor
    func update(appIcon: IconType) {
        if let item = settings {
            item.icon = appIcon
            item.modifiedAt = Date()
        } else {
            context.insert(SettingsDB(icon: appIcon))
        }
        try? context.save()
    }

    @MainActor
    func update(notification: String) {
        if let item = settings {
            item.notification = notification
            item.modifiedAt = Date()
        } else {
            context.insert(SettingsDB(notification: notification))
        }
        try? context.save()
    }

    @MainActor
    func update(postRead: Bool) {
        if let item = settings {
            item.postRead = postRead
            item.modifiedAt = Date()
        } else {
            context.insert(SettingsDB(postRead: postRead))
        }
        try? context.save()
    }

    /// Back to factory settings. The subscription is kept so a purchase is never lost.
    @MainActor
    func resetSettings(notification: String) {
        if let item = settings {
            item.mode = .system
            item.icon = .normal
            item.postRead = true
            item.notification = notification
            item.modifiedAt = Date()
        } else {
            context.insert(SettingsDB(notification: notification))
        }
        try? context.save()
    }

    @MainActor
    func update(isPatrao: Bool) {
        let date = Calendar.current.date(byAdding: .day, value: isPatrao ? +30 : -1, to: Date()) ?? Date()
        if let item = settings {
            item.subscription = Subscription(isPatrao: isPatrao, expirationDate: date)
            item.modifiedAt = Date()
        } else {
            let subscription = Subscription(isPatrao: isPatrao, expirationDate: date)
            context.insert(SettingsDB(subscription: subscription))
        }
        try? context.save()
    }

    @MainActor
    func update(expirationDate: Date) {
        if let item = settings {
            item.subscription = Subscription(isPatrao: item.subscription.isPatrao, expirationDate: expirationDate)
            item.modifiedAt = Date()
        } else {
            let subscription = Subscription(isPatrao: false, expirationDate: expirationDate)
            context.insert(SettingsDB(subscription: subscription))
        }
        try? context.save()
    }
}

// MARK: - App options -

extension Database {
    @MainActor
    var customization: CustomizationDB? {
        let customization = fetch(CustomizationDB.self)
        if customization.count > 1 {
            for index in 1..<customization.count {
                context.delete(customization[index])
            }
        }
        return customization.first
    }

    @MainActor
    func update(tabs: [AppTabs]) {
        if let item = customization {
            item.tabs = tabs
            item.modifiedAt = Date()
        } else {
            context.insert(CustomizationDB(tabs: tabs))
        }
        try? context.save()
    }

    @MainActor
    func update(social: [Social]) {
        if let item = customization {
            item.social = social
            item.modifiedAt = Date()
        } else {
            context.insert(CustomizationDB(social: social))
        }
        try? context.save()
    }

    @MainActor
    func update(news: [News]) {
        if let item = customization {
            item.news = news
            item.modifiedAt = Date()
        } else {
            context.insert(CustomizationDB(news: news))
        }
        try? context.save()
    }

    @MainActor
    func update(filter: News?) {
        if let item = customization {
            item.filter = item.rememberFilter ? filter : nil
            item.modifiedAt = Date()
        }
        try? context.save()
    }

    @MainActor
    func update(lines: Int) {
        if let item = customization {
            item.lines = lines
            item.modifiedAt = Date()
        } else {
            context.insert(CustomizationDB(lines: lines))
        }
        try? context.save()
    }

    @MainActor
    func update(rememberFilter: Bool) {
        if let item = customization {
            item.rememberFilter = rememberFilter
            item.modifiedAt = Date()
        } else {
            context.insert(CustomizationDB(rememberFilter: rememberFilter))
        }
        try? context.save()
    }
}
