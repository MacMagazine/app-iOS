@testable import FeedLibrary
import Foundation
import NetworkLibrary
import StorageLibrary
import SwiftData
import Testing

private final class PagedNetwork: Network {
    let customHost: CustomHost? = nil
    let pages: [String: String]
    private(set) var requestedPages: [String] = []

    init(pages: [String: String]) {
        self.pages = pages
    }

    func get(url: URL, headers: [String: String]?) async throws -> Data {
        let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let page = items.first { $0.name == "paged" }?.value ?? ""
        requestedPages.append(page)
        return Data((pages[page] ?? Self.feed([])).utf8)
    }

    func post(url: URL, headers: [String: String]?, body: Data) async throws -> Data {
        throw NetworkAPIError.network
    }

    func ping(url: URL) async throws {}

    static func feed(_ posts: [(id: Int, date: String)]) -> String {
        let items = posts.map {
            "<item><title>Post \($0.id)</title><pubDate>\($0.date)</pubDate>"
            + "<category>iOS</category><post-id>\($0.id)</post-id></item>"
        }
        return "<?xml version=\"1.0\"?><rss><channel>\(items.joined())</channel></rss>"
    }
}

@Suite("Trending Posts Tests")
@MainActor
struct TrendingPostsTests {
    private static let recent = "Wed, 23 Dec 2026 10:30:00 +0000"
    private static let old = "Tue, 24 Nov 2026 22:48:00 +0000"
    private let now = Date(timeIntervalSince1970: 1_798_200_000) // 25 Dec 2026 12:00 UTC

    private func makeSUT(_ network: Network) -> FeedViewModel {
        FeedViewModel(network: network, storage: Database(models: [FeedDB.self], inMemory: true))
    }

    @Test("Endpoint asks the feed for posts sorted by views")
    func mostViewedEndpoint() {
        let items = Endpoint.mostViewed(paged: 2).queryItems ?? []
        #expect(items.contains(URLQueryItem(name: "orderby", value: "post_views")))
        #expect(items.contains(URLQueryItem(name: "order", value: "desc")))
        #expect(items.contains(URLQueryItem(name: "paged", value: "2")))
    }

    @Test("Skips posts older than 7 days and keeps the views order")
    func skipsOldPosts() async throws {
        let network = PagedNetwork(pages: [
            "0": PagedNetwork.feed([(1, Self.old), (9, Self.recent), (2, Self.old), (4, Self.recent)])
        ])
        let trending = try await makeSUT(network).trending(limit: 2, now: now)
        #expect(trending.map(\.postId) == ["9", "4"])
        #expect(network.requestedPages == ["0"])
    }

    @Test("Fetches further pages only while there are too few recent posts, without repeating posts")
    func fetchesMorePages() async throws {
        let network = PagedNetwork(pages: [
            "0": PagedNetwork.feed([(1, Self.recent), (2, Self.old)]),
            "2": PagedNetwork.feed([(1, Self.recent), (3, Self.recent), (4, Self.recent)])
        ])
        let trending = try await makeSUT(network).trending(limit: 2, now: now)
        #expect(trending.map(\.postId) == ["1", "3"])
        #expect(network.requestedPages == ["0", "2"])
    }

    @Test("Returns what it found when the last page is reached")
    func returnsFewerPosts() async throws {
        let network = PagedNetwork(pages: ["0": PagedNetwork.feed([(1, Self.recent)])])
        let trending = try await makeSUT(network).trending(now: now)
        #expect(trending.map(\.postId) == ["1"])
        #expect(network.requestedPages == ["0", "2", "3"])
    }

    @Test("Throws when the network fails")
    func networkFailure() async {
        await #expect(throws: (any Error).self) {
            try await makeSUT(NetworkFailed()).trending(now: now)
        }
    }

    @Test("storedFeed reuses the stored post")
    func storedFeedReusesExisting() throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        storage.context.insert(FeedDB(postId: "1", title: "Stored", favorite: true))

        let feed = TrendingPost(postId: "1", title: "Remote", pubDate: now).storedFeed(in: storage.context)

        #expect(feed.favorite)
        #expect(try storage.context.fetchCount(FetchDescriptor<FeedDB>()) == 1)
    }

    @Test("storedFeed inserts a post the news feed hasn't brought yet")
    func storedFeedInsertsMissing() throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)

        let feed = TrendingPost(
            postId: "1", title: "Remote", pubDate: now, categories: ["NewsCategoryNews"]
        ).storedFeed(in: storage.context)

        #expect(feed.title == "Remote")
        #expect(feed.categories == ["NewsCategoryNews"])
        #expect(try storage.context.fetchCount(FetchDescriptor<FeedDB>()) == 1)
    }
}
