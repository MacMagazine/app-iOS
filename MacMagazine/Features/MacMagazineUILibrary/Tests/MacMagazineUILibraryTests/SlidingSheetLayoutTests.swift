import CoreGraphics
@testable import MacMagazineUILibrary
import Testing

@Suite("Sliding sheet layout Tests")
struct SlidingSheetLayoutTests {
    @Test("Sheet should only give up its size when the window is too small", arguments: [
        (CGSize(width: 2000, height: 1450), CGSize(width: 806, height: 904)),
        (CGSize(width: 1300, height: 700), CGSize(width: 806, height: 660)),
        (.zero, CGSize(width: 1, height: 1))
    ])
    func size(container: CGSize, expected: CGSize) {
        #expect(SlidingSheetLayout.size(CGSize(width: 806, height: 904), in: container) == expected)
    }

    @Test("A hidden sheet should be entirely below the window")
    func hiddenOffset() {
        let size = CGSize(width: 800, height: 900)
        let container = CGSize(width: 2000, height: 1400)
        let top = (container.height - size.height) / 2 + SlidingSheetLayout.hiddenOffset(of: size, in: container)
        #expect(top > container.height)
    }
}
