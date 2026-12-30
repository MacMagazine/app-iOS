import Foundation
import MacMagazineLibrary
@testable import SettingsLibrary
import StorageLibrary
import Testing

@Suite("CustomizationViewModel Tests")
@MainActor
struct CustomizationViewModelTests {

    @Test("Should default to all tabs, social and news without storage")
    func defaultsWithoutStorage() {
        let sut = CustomizationViewModel()
        sut.tabs = []
        sut.social = []
        sut.news = []

        sut.get()

        #expect(sut.tabs == AppTabs.defaultOrder)
        #expect(sut.social == Social.allCases)
        #expect(sut.news == News.allCases)
    }

    @Test("Should default to all options when nothing is stored")
    func defaultsWithEmptyStorage() {
        let sut = CustomizationViewModel()
        sut.storage = Database(models: [CustomizationDB.self], inMemory: true)
        sut.tabs = []

        sut.get()

        #expect(sut.tabs == AppTabs.defaultOrder)
    }

    @Test("Should persist and reload tabs")
    func changeTabs() async {
        let sut = CustomizationViewModel()
        sut.storage = Database(models: [CustomizationDB.self], inMemory: true)

        await sut.change([.settings, .offers, .news])
        sut.tabs = []
        sut.get()

        #expect(sut.tabs == [.settings, .offers, .news])
    }

    @Test("Should persist and reload social")
    func changeSocial() async {
        let sut = CustomizationViewModel()
        sut.storage = Database(models: [CustomizationDB.self], inMemory: true)

        await sut.change([.podcast])
        sut.social = []
        sut.get()

        #expect(sut.social == [.podcast])
    }

    @Test("Should persist and reload news")
    func changeNews() async {
        let sut = CustomizationViewModel()
        sut.storage = Database(models: [CustomizationDB.self], inMemory: true)

        await sut.change([.reviews, .rumors])
        sut.news = []
        sut.get()

        #expect(sut.news == [.reviews, .rumors])
    }

    @Test("Should update the existing record instead of creating another")
    func changeUpdatesExistingRecord() async {
        let storage = Database(models: [CustomizationDB.self], inMemory: true)
        let sut = CustomizationViewModel()
        sut.storage = storage

        await sut.change([AppTabs.news])
        await sut.change([AppTabs.search])

        #expect(storage.fetch(CustomizationDB.self).count == 1)
        #expect(storage.customization?.tabs == [.search])
    }

    @Test("Should ignore changes without storage")
    func changeWithoutStorage() async {
        let sut = CustomizationViewModel()

        await sut.change([AppTabs.news])

        #expect(sut.tabs == AppTabs.defaultOrder)
    }
}
