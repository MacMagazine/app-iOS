import SwiftUI

/// Decides how many card columns fit a container so that each card keeps a readable width.
///
/// Counting columns by the container width alone (as `CardDensity.columns` does) puts two
/// ~310 pt cards side by side on the iPhone Duo and on iPad mini, truncating the titles.
public enum CardGridLayout {
    public static let minimumCardWidth: CGFloat = 380
    public static let maximumColumns = 3
    public static let spacing: CGFloat = 20
    public static let horizontalPadding: CGFloat = 16

    public static func columnCount(for containerWidth: CGFloat) -> Int {
        let usable = containerWidth - 2 * horizontalPadding
        let fitting = Int(((usable + spacing) / (minimumCardWidth + spacing)).rounded(.down))
        return min(max(fitting, 1), maximumColumns)
    }
}
