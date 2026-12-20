@testable import MacMagazineUILibrary
import SwiftUI
import Testing

@Suite("CardGridLayout Tests")
struct CardGridLayoutTests {

    // MARK: - columnCount(for:)

    @Test("Should pick the column count from the container width", arguments: [
        (CGFloat(0), 1),
        (375, 1),
        (669, 1),
        (744, 1),
        (811, 1),
        (812, 2),
        (867, 2),
        (1_133, 2),
        (1_211, 2),
        (1_212, 3),
        (2_400, 3)
    ])
    func columnCountFromWidth(width: CGFloat, expected: Int) {
        #expect(CardGridLayout.columnCount(for: width) == expected)
    }

    @Test("Should never return less than one column")
    func atLeastOneColumn() {
        #expect(CardGridLayout.columnCount(for: -50) == 1)
    }

    @Test("Should give every column at least the minimum card width")
    func cardWidthRespectsMinimum() {
        for width in stride(from: CGFloat(300), through: 2_400, by: 10) {
            let columns = CGFloat(CardGridLayout.columnCount(for: width))
            let usable = width - 2 * CardGridLayout.horizontalPadding
            let cardWidth = (usable - (columns - 1) * CardGridLayout.spacing) / columns

            if columns > 1 {
                #expect(cardWidth >= CardGridLayout.minimumCardWidth, "width \(width)")
            }
        }
    }
}
