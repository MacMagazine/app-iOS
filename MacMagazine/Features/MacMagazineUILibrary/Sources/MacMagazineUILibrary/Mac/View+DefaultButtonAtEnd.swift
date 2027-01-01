import SwiftUI

public extension View {
    /// Makes the default button of the window scroll with this content, right after its end.
    /// The window takes the height of this content, button included.
    /// - Parameters:
    ///   - opensWindow: Whether this is the content the window opens with.
    ///   - isLoading: Whether part of the content is still to come. The window keeps its height until then.
    func defaultButtonAtEnd(opensWindow: Bool = false, isLoading: Bool = false) -> some View {
        modifier(DefaultButtonAtEndModifier(opensWindow: opensWindow, isLoading: isLoading))
    }
}

private struct DefaultButtonAtEndModifier: ViewModifier {
    @Environment(\.macWindowState) private var windowState

    let opensWindow: Bool
    let isLoading: Bool

    @State private var id = UUID()
    @State private var contentEnd: CGFloat = 0
    @State private var fittingHeight: CGFloat = 0
    @State private var isSettled = false
    @State private var wasLoading = false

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
                    placeButton(windowState)
                }
                .onScrollGeometryChange(for: CGFloat.self, of: \.fittingHeight) { _, height in
                    fittingHeight = height
                    fitWindow(windowState)
                }
                .task(id: isLoading) {
                    await waitForContent()
                    fitWindow(windowState)
                }
                .onAppear {
                    windowState.frontContent = id
                    placeButton(windowState)
                    fitWindow(windowState)
                }
        } else {
            content
        }
    }

    /// While a list takes in what was loaded, it goes through heights that are not the final one.
    private func waitForContent() async {
        if isLoading {
            isSettled = false
            wasLoading = true
            return
        }
        if wasLoading {
            do {
                try await Task.sleep(for: .milliseconds(400))
            } catch {
                return
            }
            wasLoading = false
        }
        isSettled = true
    }

    private func placeButton(_ windowState: MacWindowState) {
        guard windowState.frontContent == id else { return }
        windowState.contentEnd = contentEnd
    }

    private func fitWindow(_ windowState: MacWindowState) {
        guard windowState.frontContent == id, windowState.hasNativeButton, isSettled, !isLoading, fittingHeight > 0 else { return }
        windowState.onFittingHeightChange?(fittingHeight, opensWindow)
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
