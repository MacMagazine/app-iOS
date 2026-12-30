import CoreGraphics

enum PlayerLayout {
    /// Room left under the volume slider. Tall screens lift the controls; short ones
    /// (iPhone Duo closed) give that room back to the artwork.
    static func bottomSpacing(forHeight height: CGFloat) -> CGFloat {
        min(80, max(16, (height - 650) * 0.7))
    }
}
