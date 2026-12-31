@testable import FeedLibrary
import Foundation
import MacMagazineLibrary
import StorageLibrary
import Testing

@Suite("FeedService Tests")
@MainActor
struct FeedServiceTests {
    /// Answers like the website once the reviews have no more pages.
    private func client(reviewsStatus: Int) -> HTTPClient {
        let feed = HTTPClient.fixture("feed")
        return HTTPClient { url in
            guard url.query()?.contains("tag=review") != true else { throw HTTPError.status(reviewsStatus) }
            return try await feed.get(url)
        }
    }

    @Test("A page after the last one has no posts")
    func pageAfterTheLast() async throws {
        let sut = FeedService(client: client(reviewsStatus: 404))

        #expect(try await sut.posts(of: .reviews, page: 30).isEmpty)
    }

    @Test("A missing first page is an error", arguments: [0, 1])
    func missingFirstPage(page: Int) async throws {
        let sut = FeedService(client: client(reviewsStatus: 404))

        await #expect(throws: HTTPError.status(404)) {
            try await sut.posts(of: .reviews, page: page)
        }
    }

    @Test("Content that is not a feed is an error people can understand")
    func unreadableContent() async {
        let sut = FeedService(client: HTTPClient { _ in Data("<html><p>Wi-Fi".utf8) })

        await #expect(throws: HTTPError.unreadableContent) {
            try await sut.posts(of: .news, page: 0)
        }
    }

    @Test("Older news keep loading after a category reaches its last page")
    func keepsLoadingOlderNews() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = FeedViewModel(client: client(reviewsStatus: 404), storage: storage)

        try await sut.getFeed(page: 30)

        #expect(sut.status == .done)
        #expect(!storage.fetch(FeedDB.self).isEmpty)
    }

    @Test("A server failure in a category is still an error")
    func serverFailure() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = FeedViewModel(client: client(reviewsStatus: 500), storage: storage)

        try await sut.getFeed(page: 30)

        #expect(sut.status == .error(reason: HTTPError.status(500).localizedDescription))
        #expect(storage.fetch(FeedDB.self).isEmpty)
    }

    @Test("The page goes last in the address, so the website doesn't redirect it")
    func pageGoesLast() throws {
        let endpoint = Endpoint.posts(paged: 2, query: NewsCategory.highlights.query)

        #expect(try endpoint.url.absoluteString == "https://macmagazine.com.br/feed/?cat=674&paged=2")
    }
}
