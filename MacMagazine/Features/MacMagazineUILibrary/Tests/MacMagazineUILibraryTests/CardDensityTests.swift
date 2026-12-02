import MacMagazineLibrary
@testable import MacMagazineUILibrary
import SwiftUI
import Testing
import UIComponentsLibrary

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
        let cases: [(CardDensity, Font)] = [(.compact, .subheadline), (.regular, .headline), (.spacious, .headline)]

        for (density, expected) in cases {
            #expect(density.titleFont == expected)
            #expect(density.titleFont(style: nil) == expected)
            #expect(density.titleFont(style: .glass) == expected)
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

    @Test("Should use the highlight title font, larger for headers")
    func highlightFont() {
        let regular: [CardDensity] = [.regular, .spacious]

        #expect(CardDensity.compact.titleFont(style: .highlight) == .headline)
        #expect(CardDensity.compact.titleFont(style: .highlight, isHeader: true) == .title3)
        for density in regular {
            #expect(density.titleFont(style: .highlight) == .title3)
            #expect(density.titleFont(style: .highlight, isHeader: true) == .title2)
        }
    }
}
