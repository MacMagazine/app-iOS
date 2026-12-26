@testable import MacMagazineUILibrary
import Testing

@Suite("ClearFavoritesButton Tests")
struct ClearFavoritesButtonTests {
    @Test("Confirmation should describe how many items will be removed", arguments: [
        (ClearFavoritesButton.Kind.posts, 1, "1 post"),
        (.posts, 12, "12 posts"),
        (.podcasts, 1, "1 podcast"),
        (.podcasts, 2, "2 podcasts"),
        (.videos, 1, "1 vídeo"),
        (.videos, 5, "5 vídeos")
    ])
    func description(kind: ClearFavoritesButton.Kind, count: Int, expected: String) {
        #expect(kind.description(count: count) == expected)
    }
}
