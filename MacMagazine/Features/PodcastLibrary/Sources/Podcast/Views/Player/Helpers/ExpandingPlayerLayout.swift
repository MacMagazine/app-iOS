import CoreGraphics

enum ExpandingPlayerLayout {
    static let cornerRadius: CGFloat = 30

    private static let size = CGSize(width: 620, height: 700)
    private static let margin: CGFloat = 20

    /// Centered in the window, giving up its size only when the window is too small for it.
    static func expandedFrame(in container: CGSize) -> CGRect {
        let width = max(1, min(size.width, container.width - margin * 2))
        let height = max(1, min(size.height, container.height - margin * 2))
        return CGRect(
            x: (container.width - width) / 2,
            y: (container.height - height) / 2,
            width: width,
            height: height
        )
    }
}
