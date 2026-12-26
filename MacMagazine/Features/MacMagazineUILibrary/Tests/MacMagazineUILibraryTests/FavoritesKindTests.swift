@testable import MacMagazineUILibrary
import Testing

@Suite("FavoritesKind Tests")
struct FavoritesKindTests {
    @Test("Confirmation should describe how many items will be removed", arguments: [
        (FavoritesKind.posts, 1, "1 post"),
        (.posts, 12, "12 posts"),
        (.categoryPosts, 2, "2 posts"),
        (.offers, 1, "1 oferta"),
        (.offers, 3, "3 ofertas"),
        (.podcasts, 1, "1 podcast"),
        (.podcasts, 2, "2 podcasts"),
        (.videos, 1, "1 vídeo"),
        (.videos, 5, "5 vídeos")
    ])
    func description(kind: FavoritesKind, count: Int, expected: String) {
        #expect(kind.description(count: count) == expected)
    }

    @Test("Empty message should name what the list shows", arguments: [
        (FavoritesKind.posts, "Nenhum post favoritado"),
        (.categoryPosts, "Nenhum post favoritado nesta categoria"),
        (.offers, "Nenhuma oferta favoritada"),
        (.podcasts, "Nenhum podcast favoritado"),
        (.videos, "Nenhum vídeo favoritado")
    ])
    func emptyMessage(kind: FavoritesKind, expected: String) {
        #expect(kind.emptyMessage == expected)
    }
}
