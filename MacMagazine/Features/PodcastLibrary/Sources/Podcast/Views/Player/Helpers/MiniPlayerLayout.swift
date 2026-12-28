import CoreGraphics

enum MiniPlayerLayout {
    private static let bottomMargin: CGFloat = 20

    /// The home indicator already keeps the player away from the edge. Windows on a Mac do not have one.
    static func bottomPadding(forSafeArea safeArea: CGFloat) -> CGFloat {
        max(0, bottomMargin - safeArea)
    }
}
