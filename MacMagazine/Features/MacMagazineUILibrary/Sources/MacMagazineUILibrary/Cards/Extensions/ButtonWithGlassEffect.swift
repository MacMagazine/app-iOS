import SwiftUI

extension View {
    /// - Parameter usesDarkGlass: Darker glass with a white icon, for buttons on top of a black image.
    func buttonWithGlassEffect(usesDarkGlass: Bool = false) -> some View {
        modifier(ButtonWithGlassEffect(usesDarkGlass: usesDarkGlass))
    }
}

private struct ButtonWithGlassEffect: ViewModifier {
    let usesDarkGlass: Bool

    func body(content: Content) -> some View {
        content
            .buttonStyle(.plain)
            .foregroundStyle(usesDarkGlass ? .white : .primary)
            .frame(width: 44, height: 44)
            .contentShape(Circle())
            .tint(.primary)
            .font(.system(size: 16))
            .glassEffect(
                .regular.tint(usesDarkGlass ? .black.opacity(0.5) : nil).interactive(),
                in: .circle
            )
    }
}
