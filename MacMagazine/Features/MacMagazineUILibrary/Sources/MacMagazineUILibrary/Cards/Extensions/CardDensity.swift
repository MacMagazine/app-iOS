import MacMagazineLibrary
import SwiftUI

/// How much room a card has for its title.
public enum CardDensity {
    case compact
    case regular
    case spacious
}

public extension CardDensity {
    var titleFont: Font {
        switch self {
        case .compact: .contentTitle(.subheadline)
        case .regular, .spacious: .contentTitle(.headline)
        }
    }

    var titleLineLimit: Int {
        switch self {
        case .compact: 1
        case .regular: 2
        case .spacious: 3
        }
    }

    /// - Parameter isHeader: Whether the card is in the carousel at the top of the news, the only one with a larger title.
    func titleFont(isHeader: Bool) -> Font {
        guard isHeader else { return titleFont }
        return switch self {
        case .compact: .contentTitle(.title3)
        case .regular, .spacious: .contentTitle(.title2)
        }
    }

    func titleLineLimit(style: CardStyle?) -> Int {
        guard let style,
              style == .highlight else {
            return titleLineLimit
        }
        return switch self {
        case .compact: 1
        case .regular, .spacious: 3
        }
    }

    static func from(width: CGFloat) -> CardDensity {
        switch width {
        case ..<260: .compact
        case ..<340: .regular
        default: .spacious
        }
    }
}
