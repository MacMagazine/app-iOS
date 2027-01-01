import Foundation
@testable import MacMagazineUILibrary
import SwiftUI
import Testing
import UIKit

@Suite("Text size preferences")
@MainActor
struct TextSizePreferencesTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "text-size-\(UUID().uuidString)"))
    }

    private func preferences(system: DynamicTypeSize = .large) -> TextSizePreferences {
        TextSizePreferences(systemSize: system, defaults: defaults)
    }

    @Test("Comes with the size of the system, and follows its changes")
    func followsSystemByDefault() {
        let sut = preferences(system: .small)
        #expect(sut.usesSystemSize)
        #expect(sut.size == .small)

        sut.systemSizeDidChange(to: .xLarge)
        #expect(sut.size == .xLarge)
    }

    @Test("Leaving the size of the system changes nothing until another one is picked")
    func startsFromSystemSize() {
        let sut = preferences(system: .xLarge)
        sut.usesSystemSize = false

        #expect(sut.customSize == .xLarge)
    }

    @Test("The size picked survives relaunching and changes of the system")
    func survivesRelaunch() {
        preferences().select(at: 0)

        let restored = preferences()
        restored.systemSizeDidChange(to: .xxLarge)
        #expect(restored.size == .xSmall)
    }

    @Test("Going back to the size of the system is remembered too")
    func returnsToSystem() {
        let sut = preferences()
        sut.select(at: 6)
        sut.usesSystemSize = true

        #expect(sut.size == .large)
        #expect(preferences().usesSystemSize)
    }

    @Test("Resetting the settings brings the size of the system back for good")
    func restoringDefaults() {
        let sut = preferences()
        sut.select(at: 6)
        sut.restoreDefaults()

        #expect(sut.usesSystemSize)
        #expect(preferences().usesSystemSize)
    }

    @Test("Positions outside the scale and unknown stored values are ignored", arguments: [-1, 7])
    func ignoresInvalidValues(index: Int) {
        let sut = preferences()
        sut.select(at: index)
        #expect(sut.usesSystemSize)

        defaults.set("huge", forKey: "custom_text_size")
        #expect(preferences().usesSystemSize)
    }

    @Test("The default size is in the middle of the scale")
    func standardScale() {
        let sizes = preferences().availableSizes
        #expect(sizes.count == 7)
        #expect(sizes[3] == .large)
    }

    @Test("The accessibility sizes show up for who uses them, and stay while another one is picked")
    func accessibilityScale() {
        let sut = preferences(system: .accessibility2)
        #expect(sut.availableSizes == DynamicTypeSize.allCases)

        sut.select(at: 11)
        sut.systemSizeDidChange(to: .large)
        sut.select(at: 2)
        #expect(sut.availableSizes == DynamicTypeSize.allCases)
    }

    @Test("The window takes the size picked and gives it back to the system")
    func windowFollowsSize() async throws {
        let sut = preferences()
        let window = UIWindow()
        window.followTextSize(of: sut)
        #expect(!window.traitOverrides.contains(UITraitPreferredContentSizeCategory.self))

        sut.select(at: 6)
        await Task.yield()
        #expect(window.traitCollection.preferredContentSizeCategory == .extraExtraExtraLarge)

        sut.usesSystemSize = true
        await Task.yield()
        #expect(!window.traitOverrides.contains(UITraitPreferredContentSizeCategory.self))
    }

    @Test("The site gets the names it expects", arguments: [
        (DynamicTypeSize.xSmall, "extraSmall"),
        (.medium, "medium"),
        (.large, "large"),
        (.xxxLarge, "extraExtraExtraLarge"),
        (.accessibility1, "accessibilityMedium"),
        (.accessibility5, "accessibilityExtraExtraExtraLarge")
    ])
    func siteNames(size: DynamicTypeSize, name: String) {
        #expect(Cookies.fontSize(for: size) == name)
    }
}
