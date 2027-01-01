import SwiftUI

public struct MenuButton: View {
    private let data: CardContent
    private let usesDarkGlass: Bool

    public init(data: CardContent, usesDarkGlass: Bool = false) {
        self.data = data
        self.usesDarkGlass = usesDarkGlass
    }

    public var body: some View {
        Menu(content: {
            MenuContent(data: data)
        }, label: {
            Image(systemName: "ellipsis").buttonWithGlassEffect(usesDarkGlass: usesDarkGlass)
        })
        .accessibilityLabel("Abrir menu de opções.")
        .tooltip("Mais opções")
    }
}

public struct MenuContent: View {
    @Environment(\.highlightPostRead) private var highlightPostRead

    private let data: CardContent

    public init(data: CardContent) {
        self.data = data
    }

    public var body: some View {
        if highlightPostRead,
            let readAction = data.readAction {
            Button(readText, systemImage: readImage) {
                readAction()
            }
        }

        Button(FavoriteButton.menuTitle(favorite: data.favorite), systemImage: favoriteImage) {
            data.favoriteAction()
        }

        if let url = URL(string: data.urlToShare) {
            Button("Compartilhar", systemImage: "square.and.arrow.up") {
                SharePresenter.present(url: url, title: data.title)
            }
        }

        if let url = data.youTubeURL {
            Link(destination: url) {
                Label("Ver no YouTube", systemImage: "play.rectangle")
            }
        }
    }
}

private extension MenuContent {
    var favoriteImage: String {
        data.favorite ? "star.fill" : "star"
    }

    var readText: String {
        data.read ? "Marcar como não lido" : "Marcar como lido"
    }

    var readImage: String {
        data.read ? "circle" : "circle.fill"
    }
}
