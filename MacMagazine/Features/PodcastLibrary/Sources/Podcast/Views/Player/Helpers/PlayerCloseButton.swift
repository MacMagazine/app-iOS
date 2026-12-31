import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI

/// The iPhone closes the player by dragging it down, which is not how windows work on an iPad or a Mac.
struct PlayerCloseButton: View {
    @Environment(\.iPad) private var iPad

    /// Only one button on screen can own the Esc key: SwiftUI does not give it back once another one takes it.
    var respondsToEscape = true
    let action: () -> Void

    var body: some View {
        if iPad {
            Button(action: action, label: { Image(systemName: "xmark") })
                .tint(.primary)
                .keyboardShortcut(respondsToEscape ? .cancelAction : nil)
                .accessibilityLabel("Fechar")
                .tooltip("Fechar")
                .minimumTouchTarget()
                // The circle around the icon has a fixed size.
                .dynamicTypeSize(.large)
                .padding([.top, .leading], 10)
        }
    }
}
