import FeedLibrary
import Foundation
@testable import SearchLibrary
import StorageLibrary
import SwiftData
import Testing
import YouTubeLibrary

@Suite("LocalSearchService Tests")
@MainActor
struct LocalSearchServiceTests {
    private let service = LocalSearchService()

    // MARK: - Matching

    @Test("Should match feed items by title, excerpt or category")
    func matchesFeedFields() {
        let storage = makeStorage()
        storage.context.insert(FeedDB(postId: "title", title: "Novo iPhone chega", excerpt: ""))
        storage.context.insert(FeedDB(postId: "excerpt", title: "Outro", excerpt: "fala do iPhone"))
        storage.context.insert(FeedDB(postId: "category", title: "Mais", categories: ["iPhone"]))
        storage.context.insert(FeedDB(postId: "none", title: "Mac mini", excerpt: "desktop"))

        let results = service.search(intent: makeIntent("iphone"), context: storage.context)

        #expect(Set(results.map(\.id)) == ["title", "excerpt", "category"])
        #expect(results.allSatisfy { $0.type == .news })
    }

    @Test("Should match podcasts by title or subtitle and videos by title only")
    func matchesPodcastsAndVideos() {
        let storage = makeStorage()
        storage.context.insert(PodcastDB(postId: "pod-title", title: "iPhone no Ar"))
        storage.context.insert(PodcastDB(postId: "pod-sub", title: "Episodio", subtitle: "sobre iPhone"))
        storage.context.insert(PodcastDB(postId: "pod-none", title: "Mac"))
        storage.context.insert(makeVideo(id: "vid-title", title: "iPhone review"))
        storage.context.insert(makeVideo(id: "vid-none", title: "Mac review"))

        let results = service.search(intent: makeIntent("iphone"), context: storage.context)

        #expect(Set(results.map(\.id)) == ["pod-title", "pod-sub", "vid-title"])
    }

    @Test("An episode stored as news and as podcast appears only once, as a podcast")
    func podcastRepeatedAsNews() {
        let storage = makeStorage()
        storage.context.insert(FeedDB(postId: "714", title: "MacMagazine no Ar"))
        storage.context.insert(PodcastDB(postId: "714", title: "MacMagazine no Ar"))
        storage.context.insert(FeedDB(postId: "715", title: "MacMagazine no Ar ao vivo"))

        let results = service.search(intent: makeIntent("macmagazine no ar"), context: storage.context)

        #expect(results.count == 2)
        #expect(results.first { $0.id == "714" }?.type == .podcast)
    }

    @Test("Should return nothing when no stored item matches")
    func noMatches() {
        let storage = makeStorage()
        storage.context.insert(FeedDB(postId: "a", title: "Mac mini"))

        #expect(service.search(intent: makeIntent("watch"), context: storage.context).isEmpty)
    }

    @Test("Should return nothing for an empty store")
    func emptyStore() {
        let storage = makeStorage()

        #expect(service.search(intent: makeIntent("iphone"), context: storage.context).isEmpty)
    }

    // MARK: - Content type filtering

    @Test("Should search only the requested content types", arguments: [
        (ContentType.news, SearchResultType.news),
        (ContentType.podcast, SearchResultType.podcast),
        (ContentType.video, SearchResultType.video)
    ])
    func filtersByContentType(requested: ContentType, expected: SearchResultType) {
        let storage = makeStorage()
        storage.context.insert(FeedDB(postId: "n", title: "iPhone"))
        storage.context.insert(PodcastDB(postId: "p", title: "iPhone"))
        storage.context.insert(makeVideo(id: "v", title: "iPhone"))

        let results = service.search(intent: makeIntent("iphone", contentTypes: [requested]), context: storage.context)

        #expect(results.count == 1)
        #expect(results.first?.type == expected)
    }

    @Test("Should search every content type when none is requested")
    func searchesAllTypesByDefault() {
        let storage = makeStorage()
        storage.context.insert(FeedDB(postId: "n", title: "iPhone"))
        storage.context.insert(PodcastDB(postId: "p", title: "iPhone"))
        storage.context.insert(makeVideo(id: "v", title: "iPhone"))

        let results = service.search(intent: makeIntent("iphone"), context: storage.context)

        #expect(Set(results.map(\.type)) == [.news, .podcast, .video])
    }

    // MARK: - Sorting

    @Test("Should sort newest first for the recent preference")
    func sortsByRecency() {
        let storage = makeStorage()
        let now = Date()
        storage.context.insert(FeedDB(postId: "old-title", title: "iPhone", pubDate: now.addingTimeInterval(-10 * 86_400)))
        storage.context.insert(FeedDB(postId: "new-excerpt", title: "Outro", pubDate: now, excerpt: "iPhone"))

        let results = service.search(intent: makeIntent("iphone", sort: .recent), context: storage.context)

        #expect(results.map(\.id) == ["new-excerpt", "old-title"])
    }

    @Test("Should sort by relevance score for the relevance preference")
    func sortsByRelevance() {
        let storage = makeStorage()
        let now = Date()
        storage.context.insert(FeedDB(postId: "old-title", title: "iPhone", pubDate: now.addingTimeInterval(-10 * 86_400)))
        storage.context.insert(FeedDB(postId: "new-excerpt", title: "Outro", pubDate: now, excerpt: "iPhone"))

        let results = service.search(intent: makeIntent("iphone", sort: .relevance), context: storage.context)

        #expect(results.map(\.id) == ["old-title", "new-excerpt"])
        #expect(results[0].relevanceScore > results[1].relevanceScore)
    }
}

// MARK: - Helpers

@MainActor
private func makeStorage() -> Database {
    Database(models: [FeedDB.self, PodcastDB.self, VideoDB.self], inMemory: true)
}

private func makeIntent(
    _ query: String,
    contentTypes: Set<ContentType> = [],
    sort: SortPreference = .recent
) -> QueryIntent {
    QueryIntent(
        originalQuery: query,
        normalizedTerms: [query.lowercased()],
        entities: [],
        suggestedCategories: nil,
        sortPreference: sort,
        contentTypes: contentTypes,
        remoteSearchTerm: query
    )
}

private func makeVideo(id: String, title: String) -> VideoDB {
    VideoDB(
        artworkURL: "",
        current: 0,
        duration: "01:00",
        favorite: false,
        likes: "0",
        pubDate: "2021-02-17T20:45:21Z",
        title: title,
        videoId: id,
        views: "0"
    )
}
