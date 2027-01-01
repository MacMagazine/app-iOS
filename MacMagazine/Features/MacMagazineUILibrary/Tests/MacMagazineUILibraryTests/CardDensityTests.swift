import MacMagazineLibrary
@testable import MacMagazineUILibrary
import SwiftUI
import Testing

@Suite("CardDensity Tests")
struct CardDensityTests {

    // MARK: - from(width:)

    @Test("Should pick density from width boundaries")
    func densityFromWidth() {
        let cases: [(CGFloat, CardDensity)] = [
            (0, .compact),
            (259.9, .compact),
            (260, .regular),
            (339.9, .regular),
            (340, .spacious),
            (1_000, .spacious)
        ]

        for (width, expected) in cases {
            #expect(CardDensity.from(width: width) == expected, "width \(width)")
        }
    }

    // MARK: - Default title metrics

    @Test("Should use the default title line limit per density")
    func defaultLineLimit() {
        let cases: [(CardDensity, Int)] = [(.compact, 1), (.regular, 2), (.spacious, 3)]

        for (density, expected) in cases {
            #expect(density.titleLineLimit == expected)
            #expect(density.titleLineLimit(style: nil) == expected)
            #expect(density.titleLineLimit(style: .leadingImage) == expected)
        }
    }

    @Test("Should use the default title font per density")
    func defaultFont() {
        let cases: [(CardDensity, Font)] = [
            (.compact, .contentTitle(.subheadline)),
            (.regular, .contentTitle(.headline)),
            (.spacious, .contentTitle(.headline))
        ]

        for (density, expected) in cases {
            #expect(density.titleFont == expected)
            #expect(density.titleFont(isHeader: false) == expected)
        }
    }

    // MARK: - Highlight style

    @Test("Should use the highlight title line limit")
    func highlightLineLimit() {
        let cases: [(CardDensity, Int)] = [(.compact, 1), (.regular, 3), (.spacious, 3)]

        for (density, expected) in cases {
            #expect(density.titleLineLimit(style: .highlight) == expected)
        }
    }

    @Test("Should use a larger title font for headers")
    func headerFont() {
        let cases: [(CardDensity, Font)] = [
            (.compact, .contentTitle(.title3)),
            (.regular, .contentTitle(.title2)),
            (.spacious, .contentTitle(.title2))
        ]

        for (density, expected) in cases {
            #expect(density.titleFont(isHeader: true) == expected)
        }
    }

    @Test("A card that was not measured yet looks like one that takes the whole column of an iPhone", arguments: [nil, 0] as [CGFloat?])
    @MainActor
    func unmeasuredCard(width: CGFloat?) {
        #expect(CardDensity.from(measuredWidth: width) == CardDensity.from(measuredWidth: 370))
    }

    @Test("A measured card follows its width")
    @MainActor
    func measuredCard() {
        #expect(CardDensity.from(measuredWidth: 200 * ContentScale.factor) == .compact)
        #expect(CardDensity.from(measuredWidth: 300 * ContentScale.factor) == .regular)
    }
}
