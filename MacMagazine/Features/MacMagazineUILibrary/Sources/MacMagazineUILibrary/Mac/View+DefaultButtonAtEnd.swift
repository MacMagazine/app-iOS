import SwiftUI

public extension View {
    /// Makes the default button of the window scroll with this content, right after its end.
    /// - Parameter fitsWindow: Whether the window takes the height of this content, button included.
    func defaultButtonAtEnd(fitsWindow: Bool = false) -> some View {
        modifier(DefaultButtonAtEndModifier(fitsWindow: fitsWindow))
    }
}

private struct DefaultButtonAtEndModifier: ViewModifier {
    @Environment(\.macWindowState) private var windowState

    let fitsWindow: Bool

    @State private var contentEnd: CGFloat = 0

    func body(content: Content) -> some View {
        if let windowState {
            content
                .contentMargins(
                    .bottom,
                    windowState.hasNativeButton ? MacDefaultButton.reservedHeight : nil,
                    for: .scrollContent
                )
                .onScrollGeometryChange(for: CGFloat.self, of: \.visibleEnd) { _, end in
                    contentEnd = end
                    windowState.contentEnd = end
                }
                .onScrollGeometryChange(for: CGFloat.self, of: \.fittingHeight) { _, height in
                    guard fitsWindow, windowState.hasNativeButton else { return }
                    windowState.onFittingHeightChange?(height)
                }
                .onAppear { windowState.contentEnd = contentEnd }
        } else {
            content
        }
    }
}

extension ScrollGeometry {
    /// Where the content ends, from the top of the visible area. The height of that area is left out because
    /// SwiftUI does not tell when it changes along with the window.
    var visibleEnd: CGFloat {
        contentSize.height + contentInsets.bottom - contentOffset.y
    }

    /// The height that shows the whole content without scrolling.
    var fittingHeight: CGFloat {
        (contentInsets.top + contentSize.height + contentInsets.bottom).rounded(.up)
    }
}
