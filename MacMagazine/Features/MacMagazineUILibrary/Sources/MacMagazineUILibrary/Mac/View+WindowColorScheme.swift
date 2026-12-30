import SwiftUI

public extension View {
    /// Like `preferredColorScheme`, also for what macOS draws in the window.
    func windowColorScheme(_ colorScheme: ColorScheme?) -> some View {
        modifier(WindowColorSchemeModifier(colorScheme: colorScheme))
    }
}

private struct WindowColorSchemeModifier: ViewModifier {
    @Environment(\.macWindowState) private var windowState

    let colorScheme: ColorScheme?

    func body(content: Content) -> some View {
        content
            .preferredColorScheme(colorScheme)
            .onChange(of: colorScheme, initial: true) { windowState?.colorScheme = colorScheme }
    }
}
