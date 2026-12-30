import Foundation
@testable import MacMagazineUILibrary
import Testing

@Suite("Content zoom Tests")
@MainActor
struct ContentZoomTests {
    private let defaults: UserDefaults

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "ContentZoomTests-\(UUID().uuidString)"))
    }

    @Test("Zoom should start at the actual size")
    func startsAtActualSize() {
        let zoom = ContentZoom(defaults: defaults)
        #expect(zoom.isActualSize)
        #expect(zoom.canIncrease)
        #expect(zoom.canDecrease)
    }

    @Test("Zoom should stop at the largest and smallest levels")
    func limits() {
        let zoom = ContentZoom(defaults: defaults)
        ContentZoom.levels.forEach { _ in zoom.increase() }
        #expect(zoom.level == ContentZoom.levels.last)
        #expect(!zoom.canIncrease)

        ContentZoom.levels.forEach { _ in zoom.decrease() }
        #expect(zoom.level == ContentZoom.levels.first)
        #expect(!zoom.canDecrease)
    }

    @Test("Increasing and then decreasing should return to the actual size")
    func roundTrip() {
        let zoom = ContentZoom(defaults: defaults)
        zoom.increase()
        #expect(!zoom.isActualSize)
        zoom.decrease()
        #expect(zoom.isActualSize)
    }

    @Test("Zoom should be remembered, and reset too")
    func persistence() {
        ContentZoom(defaults: defaults).increase()
        let restored = ContentZoom(defaults: defaults)
        #expect(restored.level == 1.15)

        restored.reset()
        #expect(ContentZoom(defaults: defaults).isActualSize)
    }

    @Test("An unknown stored level should be ignored")
    func invalidStoredLevel() {
        defaults.set(42.0, forKey: "contentZoomLevel")
        #expect(ContentZoom(defaults: defaults).isActualSize)
    }
}
