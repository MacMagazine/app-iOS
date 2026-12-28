import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftUI

/// The iPhone closes the player by dragging it down, which is not how windows work on an iPad or a Mac.
struct PlayerCloseButton: View {
    @Environment(\.iPad) private var iPad

    let action: () -> Void

    var body: some View {
        if iPad {
            Button(action: action, label: { Image(systemName: "xmark") })
                .tint(.primary)
                .keyboardShortcut(.cancelAction)
                .accessibilityLabel("Fechar")
                .tooltip("Fechar")
                .minimumTouchTarget()
                .padding([.top, .leading], 10)
        }
    }
}
