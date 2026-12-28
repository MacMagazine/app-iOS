import CoreGraphics

enum SlidingSheetLayout {
    static let cornerRadius: CGFloat = 22

    private static let margin: CGFloat = 20

    /// Gives up its size only when the window is too small for it.
    static func size(_ size: CGSize, in container: CGSize) -> CGSize {
        CGSize(
            width: max(1, min(size.width, container.width - margin * 2)),
            height: max(1, min(size.height, container.height - margin * 2))
        )
    }

    /// How far down a centered sheet has to go to leave the window, shadow included.
    static func hiddenOffset(of size: CGSize, in container: CGSize) -> CGFloat {
        (container.height + size.height) / 2 + margin * 2
    }
}
