import SwiftUI

public extension View {
    /// Shows "Favoritos" below the navigation bar, which keeps the title or the picker of the section.
    func favoritesTitle(isVisible: Bool) -> some View {
        modifier(FavoritesTitleModifier(isVisible: isVisible))
    }
}

private struct FavoritesTitleModifier: ViewModifier {
    let isVisible: Bool

    func body(content: Content) -> some View {
        content
            .safeAreaBar(edge: .top) {
                if isVisible {
                    Text("Favoritos")
                        .font(.headline)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 6)
                        .glassEffect()
                        .padding(.top, 8)
                        .accessibilityAddTraits(.isHeader)
                }
            }
    }
}
