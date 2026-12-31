import CoreGraphics
@testable import MacMagazineUILibrary
import Testing

@Suite("MediaGridLayout Tests")
struct MediaGridLayoutTests {

    @Test("The number of columns follows the width", arguments: [
        (CGFloat.zero, 1), (402, 1), (620.9, 1),
        (621, 2), (834, 2), (1_000.9, 2),
        (1_001, 3), (1_376, 3)
    ])
    func columnCount(width: CGFloat, expected: Int) {
        #expect(MediaGridLayout.columnCount(for: width) == expected)
        #expect(MediaGridLayout.columns(for: width).count == expected)
    }
}
