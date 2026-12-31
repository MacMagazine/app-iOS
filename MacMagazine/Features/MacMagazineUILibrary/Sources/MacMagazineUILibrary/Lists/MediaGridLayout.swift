import SwiftUI

/// Columns of the videos and podcasts. Their cards show the title over the artwork,
/// so they can be narrower than the ones of the news (`CardGridLayout`).
enum MediaGridLayout {
    static let minimumCardWidth: CGFloat = 280
    static let spacing: CGFloat = 20

    /// Each column splits in two when it has room for another card, as in a large window on a Mac.
    static func columns(for width: CGFloat) -> [GridItem] {
        let column = GridItem(.adaptive(minimum: minimumCardWidth), spacing: spacing, alignment: .top)
        return Array(repeating: column, count: columnCount(for: width))
    }

    static func columnCount(for width: CGFloat) -> Int {
        switch width {
        case ..<621: 1
        case ..<1_001: 2
        default: 3
        }
    }
}
