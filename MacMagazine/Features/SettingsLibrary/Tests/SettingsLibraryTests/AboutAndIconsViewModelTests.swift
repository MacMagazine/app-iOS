import Foundation
import MacMagazineLibrary
@testable import SettingsLibrary
import Testing

@Suite("AboutViewModel.ButtonAction Tests")
struct AboutButtonActionTests {

    @Test("Should expose title and url per action")
    func titleAndURL() {
        #expect(AboutViewModel.ButtonAction.terms.title == "Termos de Uso")
        #expect(AboutViewModel.ButtonAction.terms.url == URLs.terms)
        #expect(AboutViewModel.ButtonAction.privacy.title == "Política de Privacidade")
        #expect(AboutViewModel.ButtonAction.privacy.url == URLs.privacy)
        #expect(AboutViewModel.ButtonAction.none.title.isEmpty)
        #expect(AboutViewModel.ButtonAction.none.url.isEmpty)
    }
}

@Suite("App Store review link Tests")
struct WriteReviewURLTests {

    @Test("Should open the MacMagazine review page on the App Store")
    func writeReviewURL() throws {
        let components = try #require(URLComponents(string: URLs.writeReview))

        #expect(components.scheme == "https")
        #expect(components.host == "apps.apple.com")
        #expect(components.path == "/app/id1119015915")
        #expect(components.queryItems == [URLQueryItem(name: "action", value: "write-review")])
    }
}

@Suite("IconsViewModel Tests")
@MainActor
struct IconsViewModelTests {

    @Test("Should default to the normal icon without storage")
    func defaultsToNormal() {
        let sut = IconsViewModel()
        sut.icon = .alternative

        sut.get()

        #expect(sut.icon == .normal)
    }

    @Test("Should load the stored icon")
    func loadsStoredIcon() {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        storage.update(appIcon: .alternative)
        let sut = IconsViewModel()
        sut.storage = storage

        sut.get()

        #expect(sut.icon == .alternative)
    }

    @Test("Should map icon types to asset names")
    func iconAssetNames() {
        #expect(IconType.normal.appIcon == "mm_icon_normal")
        #expect(IconType.alternative.appIcon == "mm_icon_inverted")
    }
}
