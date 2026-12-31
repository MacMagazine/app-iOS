import FeedLibrary
import Foundation
import SwiftData

@MainActor
protocol LocalSearchServiceProtocol {
    func search(intent: QueryIntent, context: ModelContext) -> [SearchResult]
}

struct LocalSearchService: LocalSearchServiceProtocol {
    private let scorer = RelevanceScorer()

    @MainActor
    func search(
        intent: QueryIntent,
        context: ModelContext
    ) -> [SearchResult] {
        var results: [SearchResult] = []

        let shouldSearchNews = intent.contentTypes.isEmpty || intent.contentTypes.contains(.news)
        let shouldSearchPodcasts = intent.contentTypes.isEmpty || intent.contentTypes.contains(.podcast)

        if shouldSearchNews {
            results += searchFeed(intent: intent, context: context)
        }
        if shouldSearchPodcasts {
            results += searchPodcasts(intent: intent, context: context)
        }

        var scored = results.withoutPodcastsRepeatedAsNews
        for index in scored.indices {
            scored[index].relevanceScore = scorer.score(result: scored[index], intent: intent)
        }

        switch intent.sortPreference {
        case .recent:
            return scored.sorted { $0.pubDate > $1.pubDate }
        case .relevance:
            return scored.sorted { $0.relevanceScore > $1.relevanceScore }
        }
    }
}

// MARK: - SwiftData Queries

private extension LocalSearchService {

    func searchFeed(intent: QueryIntent, context: ModelContext) -> [SearchResult] {
        let query = intent.originalQuery.lowercased()
        let descriptor = FetchDescriptor<FeedDB>(
            sortBy: [SortDescriptor(\FeedDB.pubDate, order: .reverse)]
        )

        guard let allFeed = try? context.fetch(descriptor) else { return [] }

        return allFeed
            .filter { item in
                item.title.localizedStandardContains(query)
                    || item.excerpt.localizedStandardContains(query)
                    || item.categories.contains { $0.localizedStandardContains(query) }
            }
            .map { $0.toSearchResult() }
    }

    func searchPodcasts(intent: QueryIntent, context: ModelContext) -> [SearchResult] {
        let query = intent.originalQuery.lowercased()
        let descriptor = FetchDescriptor<PodcastDB>(
            sortBy: [SortDescriptor(\PodcastDB.pubDate, order: .reverse)]
        )

        guard let allPodcasts = try? context.fetch(descriptor) else { return [] }

        return allPodcasts
            .filter { item in
                item.title.localizedStandardContains(query)
                    || item.subtitle.localizedStandardContains(query)
            }
            .map { $0.toSearchResult() }
    }
}
