import MacMagazineLibrary
import MacMagazineUILibrary
import Testing

@Suite("ListStatus Tests")
struct ListStatusTests {

    @Test("Loading takes precedence over everything else")
    func loadingWins() {
        #expect(ListStatus(status: .loading, favorite: true, isSearching: false, quantity: 0) == .loading)
    }

    @Test("An empty list with no filters is shown as an error that can be retried")
    func emptyListIsError() {
        let sut = ListStatus(status: .done, favorite: false, isSearching: false, quantity: 0)

        #expect(sut == .failure)
    }

    @Test("A failure with nothing to show can be retried")
    func errorWithoutContent() {
        #expect(ListStatus(status: .error(reason: "Falha"), favorite: false, isSearching: false, quantity: 0) == .failure)
    }

    @Test("A populated list shows nothing")
    func populatedListIsHidden() {
        #expect(ListStatus(status: .done, favorite: false, isSearching: false, quantity: 10) == .hidden)
    }

    @Test("An empty favorites list explains there are no favorites")
    func emptyFavorites() {
        let sut = ListStatus(status: .done, favorite: true, isSearching: false, quantity: 0)

        #expect(sut == .empty(title: "Favoritos", message: "Nenhum conteúdo favoritado.", systemImage: "star.fill"))
    }

    @Test("An empty search explains nothing was found")
    func emptySearch() {
        let sut = ListStatus(status: .done, favorite: false, isSearching: true, quantity: 0)

        #expect(sut == .empty(title: "Busca", message: "Nenhum conteúdo encontrado.", systemImage: "exclamationmark.magnifyingglass"))
    }

    @Test("A failed refresh over existing favorites surfaces the reason")
    func errorOverExistingFavorites() {
        let sut = ListStatus(status: .error(reason: "Falha"), favorite: true, isSearching: false, quantity: 3)

        #expect(sut == .refreshFailed(reason: "Falha"))
    }

    @Test("A populated favorites list without error shows nothing")
    func populatedFavoritesHidden() {
        #expect(ListStatus(status: .done, favorite: true, isSearching: false, quantity: 3) == .hidden)
    }
}
