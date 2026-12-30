import FeedLibrary
import Foundation
import NetworkLibrary
@testable import NewsLibrary
import StorageLibrary
import SwiftData
import Testing

@Suite("LinkedPostManager Tests")
@MainActor
struct LinkedPostManagerTests {
    private let storage = Database(models: [FeedDB.self], inMemory: true)
    private let link = "https://macmagazine.com.br/post/2025/12/03/spotify-libera-wrapped-2025-com-modo-competitivo/"

    // MARK: - State

    @Test("Should not offer favorite for pages that are not posts")
    func ignoresOtherPages() async throws {
        let url = try #require(URL(string: "https://macmagazine.com.br/ofertas/"))
        let sut = LinkedPostManager(storage: storage, network: NetworkFailed())

        try await sut.toggleFavorite(url)

        #expect(sut.isFavorite(url) == nil)
        #expect(sut.title(for: url) == nil)
    }

    @Test("Should start as not favorite when the post is not stored")
    func unknownPostStartsUnfavorited() throws {
        let sut = LinkedPostManager(storage: storage, network: NetworkFailed())

        #expect(sut.isFavorite(try url()) == false)
        #expect(sut.title(for: try url()) == nil)
    }

    // MARK: - Stored posts

    @Test("Should toggle a stored post without using the network")
    func togglesStoredPost() async throws {
        let post = FeedDB(postId: "1", title: "Spotify", link: link)
        storage.sharedModelContainer.mainContext.insert(post)
        let sut = LinkedPostManager(storage: storage, network: NetworkFailed())

        try await sut.toggleFavorite(try url())
        #expect(post.favorite)
        #expect(sut.isFavorite(try url()) == true)
        #expect(sut.title(for: try url()) == "Spotify")

        try await sut.toggleFavorite(try url())
        #expect(!post.favorite)
        #expect(sut.isFavorite(try url()) == false)
    }

    @Test("Should mark a stored post as read")
    func marksStoredPostAsRead() throws {
        let post = FeedDB(postId: "1", title: "Spotify", link: link)
        storage.sharedModelContainer.mainContext.insert(post)
        let sut = LinkedPostManager(storage: storage, network: NetworkFailed())

        #expect(sut.markAsRead(try url()))
        #expect(post.read)
        #expect(!post.favorite)
    }

    // MARK: - Posts not stored yet

    @Test("Should not store a post just because it was read")
    func readingDoesNotStoreMissingPost() throws {
        let sut = LinkedPostManager(storage: storage, network: feedNetwork)

        #expect(!sut.markAsRead(try url()))
        #expect(try storedPosts().isEmpty)
    }

    @Test("Should download and favorite only the linked post")
    func downloadsMissingPost() async throws {
        let sut = LinkedPostManager(storage: storage, network: feedNetwork)

        try await sut.toggleFavorite(try url())

        let posts = try storedPosts()
        #expect(posts.map(\.link) == [link])
        #expect(posts.first?.favorite == true)
        #expect(posts.first?.read == true)
        #expect(posts.first?.postId.isEmpty == false)
        #expect(sut.isFavorite(try url()) == true)
    }

    @Test("Should go back to not favorite when the download fails")
    func revertsOnFailure() async throws {
        let sut = LinkedPostManager(storage: storage, network: NetworkFailed())

        await #expect(throws: (any Error).self) {
            try await sut.toggleFavorite(try url())
        }

        #expect(sut.isFavorite(try url()) == false)
        #expect(try storedPosts().isEmpty)
    }

    @Test("Should fail without storing anything when the site doesn't list the post")
    func failsWhenPostIsMissing() async throws {
        let missing = try #require(URL(string: "https://macmagazine.com.br/post/2025/12/03/nao-existe/"))
        let sut = LinkedPostManager(storage: storage, network: feedNetwork)

        await #expect(throws: LinkedPostManager.FavoriteError.self) {
            try await sut.toggleFavorite(missing)
        }

        #expect(sut.isFavorite(missing) == false)
        #expect(try storedPosts().isEmpty)
    }

    @Test("Should answer right away and respect a second tap made during the download")
    func undoesWhileDownloading() async throws {
        let network = GatedNetwork(base: feedNetwork)
        let sut = LinkedPostManager(storage: storage, network: network)
        let postURL = try url()

        let download = Task { try await sut.toggleFavorite(postURL) }
        await network.waitForRequest()
        #expect(sut.isFavorite(postURL) == true)

        try await sut.toggleFavorite(postURL)
        #expect(sut.isFavorite(postURL) == false)

        network.release()
        try await download.value

        #expect(sut.isFavorite(postURL) == false)
        #expect(try storedPosts().first?.favorite == false)
    }
}

// MARK: - Helpers

private extension LinkedPostManagerTests {
    var feedNetwork: Network & Sendable {
        NetworkFactory.make(mapper: [
            NetworkMockData(api: "/feed/", filename: "feed", bundlePath: Bundle.module.resourcePath)
        ])
    }

    func url() throws -> URL {
        try #require(URL(string: link))
    }

    func storedPosts() throws -> [FeedDB] {
        try storage.sharedModelContainer.mainContext.fetch(FetchDescriptor<FeedDB>())
    }
}

/// Holds every request until `release()`, so tests can act in the middle of a download.
private final class GatedNetwork: Network, Sendable {
    let customHost: CustomHost? = nil

    private let base: Network & Sendable
    private let requests = AsyncStream<Void>.makeStream()
    private let gate = AsyncStream<Void>.makeStream()

    init(base: Network & Sendable) {
        self.base = base
    }

    func waitForRequest() async {
        for await _ in requests.stream { return }
    }

    func release() {
        gate.continuation.finish()
    }

    func get(url: URL, headers: [String: String]?) async throws -> Data {
        requests.continuation.yield()
        for await _ in gate.stream {}
        return try await base.get(url: url, headers: headers)
    }

    func post(url: URL, headers: [String: String]?, body: Data) async throws -> Data {
        try await base.post(url: url, headers: headers, body: body)
    }

    func ping(url: URL) async throws {
        try await base.ping(url: url)
    }
}
