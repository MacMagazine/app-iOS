import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct FavoriteButton: View {
    let favorite: Bool
    let showsTitle: Bool
    let action: () -> Void

    /// - Parameter showsTitle: For menus and accessibility actions. A toolbar removes the circle around a button
    ///   that has a title, even when only its icon is visible.
    public init(
        favorite: Bool,
        showsTitle: Bool = false,
        action: @escaping () -> Void
    ) {
        self.favorite = favorite
        self.showsTitle = showsTitle
        self.action = action
    }

    public var body: some View {
        Button {
            action()
#if canImport(UIKit)
            UIAccessibility.post(
                notification: .announcement,
                argument: Self.announcement(wasFavorite: favorite)
            )
#endif
        } label: {
            if showsTitle {
                Label(title, systemImage: icon)
            } else {
                Image(systemName: icon)
            }
        }
        .accessibilityLabel(title)
        .accessibilityValue(favorite ? "Favoritado." : "Não favoritado.")
        .tooltip(favorite ? "Remover dos Favoritos" : "Adicionar aos Favoritos")
    }

    /// Says what the tap does, because menus on the Mac don't show the star.
    public static func menuTitle(favorite: Bool) -> String {
        favorite ? "Remover favorito" : "Favoritar"
    }

    static func announcement(wasFavorite: Bool) -> String {
        wasFavorite ? "Não favoritado." : "Favoritado."
    }
}

private extension FavoriteButton {
    var title: String { favorite ? "Desfavoritar" : "Favoritar" }
    var icon: String { "star\(favorite ? ".fill" : "")" }
}
