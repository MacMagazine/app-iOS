import SwiftUI

extension View {
    /// Fixed point size at the default text size that still grows with Dynamic Type.
    func scaledIconFont(size: CGFloat, relativeTo style: Font.TextStyle) -> some View {
        modifier(ScaledIconFont(size: size, relativeTo: style))
    }
}

private struct ScaledIconFont: ViewModifier {
    @ScaledMetric private var size: CGFloat

    init(size: CGFloat, relativeTo style: Font.TextStyle) {
        _size = ScaledMetric(wrappedValue: size, relativeTo: style)
    }

    func body(content: Content) -> some View {
        content.font(.system(size: size))
    }
}
