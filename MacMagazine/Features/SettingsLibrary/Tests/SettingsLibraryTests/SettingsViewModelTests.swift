import Foundation
import MacMagazineLibrary
@testable import SettingsLibrary
import StorageLibrary
import Testing

@Suite("SettingsViewModel Tests")
@MainActor
struct SettingsViewModelTests {

    // MARK: - Initial State Tests

    @Test("Should start with nil color schema")
    func initialColorSchemaIsNil() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        #expect(sut.colorSchema == nil)
    }

    @Test("Should start with all social options")
    func initialSocialOptionsAreAll() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        #expect(sut.social == Social.allCases)
    }

    @Test("Should start with all news options")
    func initialNewsOptionsAreAll() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        #expect(sut.news == News.allCases)
    }

    @Test("Should start with isLive as false")
    func initialIsLiveIsFalse() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        #expect(!sut.isLive)
    }

    @Test("Should start with removeAds as false")
    func initialRemoveAdsIsFalse() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        #expect(!sut.removeAds)
    }

    // MARK: - Tabs Filtering Tests

    @Test("MM Live never takes a tab", arguments: [true, false])
    func tabsNeverIncludeLive(isLive: Bool) {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.isLive = isLive

        #expect(sut.tabs == AppTabs.defaultOrder)
    }

    // MARK: - Color Schema Tests

    @Test("Should support light color schema")
    func lightColorSchema() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.colorSchema = .light

        #expect(sut.colorSchema == .light)
    }

    @Test("Should support dark color schema")
    func darkColorSchema() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.colorSchema = .dark

        #expect(sut.colorSchema == .dark)
    }

    @Test("Should support nil color schema for system default")
    func systemColorSchema() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.colorSchema = nil

        #expect(sut.colorSchema == nil)
    }

    // MARK: - Social Options Tests

    @Test("Should update social options")
    func updateSocialOptions() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        let customSocial: [Social] = [.videos, .podcast]
        sut.social = customSocial

        #expect(sut.social == customSocial)
    }

    @Test("Should allow empty social options")
    func emptySocialOptions() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.social = []

        #expect(sut.social.isEmpty)
    }

    // MARK: - News Options Tests

    @Test("Should update news options")
    func updateNewsOptions() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        let customNews: [News] = [.highlights, .reviews]
        sut.news = customNews

        #expect(sut.news == customNews)
    }

    @Test("Should allow empty news options")
    func emptyNewsOptions() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.news = []

        #expect(sut.news.isEmpty)
    }

    // MARK: - RemoveAds Tests

    @Test("Should update removeAds flag")
    func updateRemoveAds() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.removeAds = true

        #expect(sut.removeAds)
    }

    // MARK: - Live Status Tests

    @Test("Should update isLive flag")
    func updateIsLive() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let sut = SettingsViewModel(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        sut.isLive = true

        #expect(sut.isLive)
    }

    // MARK: - Subscription Entitlement Tests

    @Test("Should wire the injected SubscriptionViewModel to the shared storage")
    func subscriptionViewModelSharesStorage() {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let subscriptionViewModel = SubscriptionViewModel(service: FakeSubscriptionService())
        let sut = SettingsViewModel(
            storage: storage,
            models: [SettingsDB.self, CustomizationDB.self],
            subscriptionViewModel: subscriptionViewModel
        )

        #expect(sut.subscriptionViewModel.storage != nil)
    }

    @Test("refreshSubscriptionEntitlement() restores entitlements without visiting the Settings screen")
    func refreshSubscriptionEntitlementRestoresEntitlements() async {
        let storage = Database(
            models: [SettingsDB.self, CustomizationDB.self],
            inMemory: true
        )
        let fake = FakeSubscriptionService()
        fake.expiration = .now.addingTimeInterval(86_400)
        let subscriptionViewModel = SubscriptionViewModel(service: fake)
        let sut = SettingsViewModel(
            storage: storage,
            models: [SettingsDB.self, CustomizationDB.self],
            subscriptionViewModel: subscriptionViewModel
        )

        await sut.refreshSubscriptionEntitlement()

        #expect(sut.subscriptionViewModel.isValidSubscription)
        #expect(storage.settings?.subscription.removeAds == true)
    }
}
