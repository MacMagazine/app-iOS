import FeedLibrary
import Foundation
@testable import SearchLibrary
import Testing

@Suite("SearchResultMerger Tests")
struct SearchResultMergerTests {
    let merger = SearchResultMerger()
    let processor = QueryProcessor()

    func makeResult(
        id: String,
        type: SearchResultType = .news,
        title: String = "Test",
        pubDate: Date = Date(),
        favorite: Bool = false
    ) -> SearchResult {
        SearchResult(
            id: id,
            type: type,
            pubDate: pubDate,
            relevanceScore: 0,
            feedDB: nil,
            podcastDB: nil,
            video: nil
        )
    }

    @Test("Deduplicates by normalized ID")
    func deduplication() {
        let intent = processor.process("iPhone")
        let local = [makeResult(id: "news_123", title: "iPhone 17")]
        let remote = [makeResult(id: "remote_news_123", title: "iPhone 17")]

        let merged = merger.merge(existing: local, incoming: remote, intent: intent)
        #expect(merged.count == 1)
    }

    @Test("Local results take precedence over remote")
    func localPrecedence() {
        let intent = processor.process("iPhone")
        let local = [makeResult(id: "news_123", title: "iPhone 17", favorite: true)]
        let remote = [makeResult(id: "remote_news_123", title: "iPhone 17", favorite: false)]

        let merged = merger.merge(existing: local, incoming: remote, intent: intent)
        #expect(merged.count == 1)
    }

    @Test("Merges different result types")
    func mergesDifferentTypes() {
        let intent = processor.process("Apple")
        let local = [makeResult(id: "news_1", type: .news)]
        let remote = [makeResult(id: "podcast_1", type: .podcast)]

        let merged = merger.merge(existing: local, incoming: remote, intent: intent)
        #expect(merged.count == 2)
    }

    @Test("An episode also stored as news appears only once, as a podcast")
    func podcastRepeatedAsNews() {
        let intent = processor.process("MacMagazine no Ar")
        let news = FeedDB(postId: "714", title: "MacMagazine no Ar #714").toSearchResult()
        let podcast = PodcastDB(postId: "714", title: "MacMagazine no Ar #714").toSearchResult()
        let otherNews = FeedDB(postId: "715", title: "MacMagazine no Ar ao vivo").toSearchResult()

        let merged = merger.merge(existing: [news, otherNews], incoming: [podcast], intent: intent)

        #expect(merged.count == 2)
        #expect(Set(merged.map(\.id)) == ["714", "715"])
        #expect(merged.first { $0.id == "714" }?.type == .podcast)
    }

    @Test("Recency sort: newest pubDate first when recency keyword used")
    func sortedByPubDate() {
        let intent = processor.process("test recente")
        let older = makeResult(id: "news_1", pubDate: Date(timeIntervalSinceNow: -86_400))
        let newer = makeResult(id: "news_2", pubDate: Date())

        let merged = merger.merge(existing: [older], incoming: [newer], intent: intent)
        #expect(intent.sortPreference == .recent)
        #expect(merged.first?.id == "news_2")
        #expect(merged.last?.id == "news_1")
    }

    @Test("Relevance sort: higher-scoring result first when no recency keyword")
    func relevanceSortPrioritizesScore() {
        let intent = processor.process("iPhone")
        #expect(intent.sortPreference == .relevance)

        let highMatch = makeResult(id: "news_1", title: "iPhone 17 review", pubDate: Date(timeIntervalSinceNow: -86_400))
        let lowMatch = makeResult(id: "news_2", title: "Something else", pubDate: Date())

        let merged = merger.merge(existing: [lowMatch], incoming: [highMatch], intent: intent)
        #expect(merged.first?.id == "news_2")
    }

    @Test("Relevance sort: old results with the same words come newest first")
    func relevanceTie() {
        let days = (0..<20).map { Date(timeIntervalSince1970: Double($0) * 86_400) }
        let results = days.shuffled().map { day in
            FeedDB(postId: "\(day.timeIntervalSince1970)", title: "iPhone", pubDate: day).toSearchResult()
        }

        let merged = merger.merge(existing: results, incoming: [], intent: processor.process("iphone"))

        #expect(merged.map(\.pubDate) == days.reversed())
    }

    @Test("Empty merge returns empty")
    func emptyMerge() {
        let intent = processor.process("test")
        let merged = merger.merge(existing: [], incoming: [], intent: intent)
        #expect(merged.isEmpty)
    }
}
