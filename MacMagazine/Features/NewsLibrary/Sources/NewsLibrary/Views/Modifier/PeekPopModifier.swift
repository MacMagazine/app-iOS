import FeedLibrary
import MacMagazineUILibrary
import SwiftUI

extension View {
    func peekAndPop(
        item: FeedDB,
        open: ((FeedDB) -> Void)?,
        favorite: (@MainActor () -> Void)?,
        read: (@MainActor () -> Void)?
    ) -> some View {
        modifier(PeekPopModifier(
            item: item,
            open: open,
            favorite: favorite,
            read: read
        ))
    }
}

private struct PeekPopModifier: ViewModifier {
    /// The page starts empty, so the preview has no size of its own.
    private enum Preview {
        static let size = CGSize(width: 390, height: 600)
    }

    let item: FeedDB
    let open: ((FeedDB) -> Void)?
    let favorite: (@MainActor () -> Void)?
    let read: (@MainActor () -> Void)?

    func body(content: Content) -> some View {
        content
            .contextMenu {
                openPost
                readPost
                favoritePost
                sharePost
            } preview: {
                MMWebView(url: item.link)
                    .frame(idealWidth: Preview.size.width, idealHeight: Preview.size.height)
            }
    }
}

private extension PeekPopModifier {
    @ViewBuilder
    var openPost: some View {
        if let open {
            Button { open(item) }
            label: { Label("Abrir post", systemImage: "newspaper") }
        }
    }

    @ViewBuilder
    var favoritePost: some View {
        if let favorite {
            Button { favorite() }
            label: { Label(FavoriteButton.menuTitle(favorite: item.favorite), systemImage: favoriteImage) }
        }
    }

    @ViewBuilder
    var sharePost: some View {
        if let url = URL(string: item.link) {
            Button { SharePresenter.present(url: url, title: item.title) }
            label: { Label("Compartilhar", systemImage: "square.and.arrow.up") }
        }
    }

    @ViewBuilder
    var readPost: some View {
        if let read {
            Button { read() }
            label: { Label(readText, systemImage: readImage) }
        }
    }
}

private extension PeekPopModifier {
    var favoriteImage: String {
        item.favorite ? "star.fill" : "star"
    }

    var readText: String {
        item.read ? "Marcar como não lido" : "Marcar como lido"
    }

    var readImage: String {
        item.read ? "circle" : "circle.fill"
    }
}
