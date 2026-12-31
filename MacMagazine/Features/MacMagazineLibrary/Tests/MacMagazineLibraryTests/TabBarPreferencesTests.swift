import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("Tab bar preferences")
@MainActor
struct TabBarPreferencesTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "tab-bar-\(UUID().uuidString)"))
    }

    @Test("Comes with the titles of the tabs")
    func showsTitlesByDefault() {
        #expect(!TabBarPreferences(defaults: defaults).showsOnlyIcons)
    }

    @Test("Showing only the icons survives relaunching")
    func survivesRelaunch() {
        TabBarPreferences(defaults: defaults).showsOnlyIcons = true

        #expect(TabBarPreferences(defaults: defaults).showsOnlyIcons)
    }

    @Test("Resetting the settings brings the titles back for good")
    func restoringDefaults() {
        let sut = TabBarPreferences(defaults: defaults)
        sut.showsOnlyIcons = true

        sut.restoreDefaults()

        #expect(!sut.showsOnlyIcons)
        #expect(!TabBarPreferences(defaults: defaults).showsOnlyIcons)
    }
}
