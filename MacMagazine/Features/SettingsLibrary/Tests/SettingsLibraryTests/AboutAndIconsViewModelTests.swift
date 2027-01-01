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

    // MARK: - Harness

    @MainActor
    final class Harness {
        var appIcon: String?
        var supportsAlternateIcons = true
        var failure: (any Error)?

        var dependencies: IconsViewModel.Dependencies {
            .init(
                supportsAlternateIcons: { [self] in supportsAlternateIcons },
                currentAppIcon: { [self] in appIcon },
                setAppIcon: { [self] name in
                    if let failure { throw failure }
                    appIcon = name
                }
            )
        }
    }

    private func makeSUT(harness: Harness, storage: Database? = nil) -> IconsViewModel {
        let sut = IconsViewModel()
        sut.dependencies = harness.dependencies
        sut.storage = storage
        return sut
    }

    // MARK: - Current icon

    @Test("Should show the icon this device is using", arguments: IconType.allCases)
    func readsDeviceIcon(icon: IconType) {
        let harness = Harness()
        harness.appIcon = icon.appIcon
        let sut = makeSUT(harness: harness)

        sut.get()

        #expect(sut.icon == icon)
    }

    @Test("Should ignore the icon another device saved in iCloud")
    func ignoresSyncedIcon() {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        storage.update(appIcon: .alternative)
        let sut = makeSUT(harness: Harness(), storage: storage)

        sut.get()

        #expect(sut.icon == .normal)
    }

    @Test("Should treat the retired copy of the primary icon as the default")
    func retiredIconIsNormal() {
        #expect(IconType(appIcon: "mm_icon_normal") == .normal)
    }

    // MARK: - Change

    @Test("Should apply every icon and save only values older versions can read", arguments: [
        (IconType.normal, IconType.normal),
        (.normalDark, .normal),
        (.alternative, .alternative),
        (.alternativeDark, .alternative)
    ])
    func changesIcon(icon: IconType, saved: IconType) async {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        let harness = Harness()
        let sut = makeSUT(harness: harness, storage: storage)

        await sut.change(icon)

        #expect(harness.appIcon == icon.appIcon)
        #expect(sut.icon == icon)
        #expect(storage.settings?.icon == saved)
        #expect(!sut.error)
    }

    @Test("Should report the error and keep the icon when the system refuses the change")
    func reportsFailure() async {
        let harness = Harness()
        harness.failure = CocoaError(.featureUnsupported)
        let sut = makeSUT(harness: harness)

        await sut.change(.alternativeDark)

        #expect(sut.error)
        #expect(sut.icon == .normal)
    }

    @Test("Should do nothing where alternate icons are not supported")
    func unsupported() async {
        let harness = Harness()
        harness.supportsAlternateIcons = false
        let sut = makeSUT(harness: harness)

        await sut.change(.alternative)

        #expect(sut.icon == .normal)
        #expect(harness.appIcon == nil)
    }

    // MARK: - Names

    @Test("Should map icon types to asset names")
    func iconAssetNames() {
        #expect(IconType.normal.appIcon == nil)
        #expect(IconType.normalDark.appIcon == "mm_icon_normal_dark")
        #expect(IconType.alternative.appIcon == "mm_icon_inverted")
        #expect(IconType.alternativeDark.appIcon == "mm_icon_inverted_dark")
    }
}
