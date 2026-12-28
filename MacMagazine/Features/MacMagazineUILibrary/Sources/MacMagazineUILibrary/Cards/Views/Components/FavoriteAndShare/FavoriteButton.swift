import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

public struct FavoriteButton: View {
    let name: String?
    let favorite: Bool
    let showsTitle: Bool
    let action: () -> Void

    /// - Parameter showsTitle: For menus and accessibility actions. A toolbar removes the circle around a button
    ///   that has a title, even when only its icon is visible.
    public init(
        name: String? = nil,
        favorite: Bool,
        showsTitle: Bool = false,
        action: @escaping () -> Void
    ) {
        self.name = name
        self.favorite = favorite
        self.showsTitle = showsTitle
        self.action = action
    }

    public var body: some View {
        if let name {
            Button(action: {
                action(argument: name)
            }, label: {
                Image(systemName: "star\(favorite ? ".fill" : "")")
            })
            .accessibilityLabel("Favoritar o \(name).")
        } else {
            Button(action: {
                action(argument: nil)
            }, label: {
                if showsTitle {
                    Label(title, systemImage: icon)
                } else {
                    Image(systemName: icon)
                }
            })
            .accessibilityLabel(title)
            .accessibilityValue(favorite ? "Favoritado." : "Não favoritado.")
            .tooltip(favorite ? "Remover dos Favoritos" : "Adicionar aos Favoritos")
        }
    }
}

private extension FavoriteButton {
    var title: String { favorite ? "Desfavoritar" : "Favoritar" }
    var icon: String { "star\(favorite ? ".fill" : "")" }

    func action(argument: String?) {
        action()
#if canImport(UIKit)
        UIAccessibility.post(
            notification: .announcement,
            argument: content(with: argument)
        )
#endif
    }

    func content(with name: String?) -> String {
        if let name {
            return favorite ? "\(name) favoritado." : "\(name) não favoritado."
        } else {
            return favorite ? "Não favoritado." : "Favoritado."
        }
    }
}
