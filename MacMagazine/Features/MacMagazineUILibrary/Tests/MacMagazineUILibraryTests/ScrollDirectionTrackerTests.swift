import CoreGraphics
@testable import MacMagazineUILibrary
import Testing

@Suite("Scroll direction Tests")
struct ScrollDirectionTrackerTests {
    @Test("Should follow the direction of the finger", arguments: [
        ([-10, -23], false),
        ([-10, -24], true),
        ([-100, -90, -80], true),
        ([-100, -90, -76], false),
        ([60, 40], false),
        ([60, 36], true)
    ] as [([CGFloat], Bool)])
    func direction(translations: [CGFloat], isScrollingDown: Bool) {
        #expect(tracker(after: translations).isScrollingDown == isScrollingDown)
    }

    @Test("A new touch should keep the direction and measure from its own start")
    func newTouch() {
        var sut = tracker(after: [-100])
        sut.begin()
        sut.move(to: 20)
        #expect(sut.isScrollingDown)
        sut.move(to: 24)
        #expect(!sut.isScrollingDown)
    }

    @Test("Resetting should forget the direction")
    func reset() {
        var sut = tracker(after: [-100])
        sut.reset()
        #expect(!sut.isScrollingDown)
    }

    private func tracker(after translations: [CGFloat]) -> ScrollDirectionTracker {
        var sut = ScrollDirectionTracker()
        sut.begin()
        translations.forEach { sut.move(to: $0) }
        return sut
    }
}
