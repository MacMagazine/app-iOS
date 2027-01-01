import Foundation

protocol SearchResultMergerProtocol {
    func merge(existing: [SearchResult], incoming: [SearchResult], intent: QueryIntent) -> [SearchResult]
}

struct SearchResultMerger: SearchResultMergerProtocol {
    private static let websiteResultsPerVideo = 3

    private let scorer = RelevanceScorer()

    func merge(
        existing: [SearchResult],
        incoming: [SearchResult],
        intent: QueryIntent
    ) -> [SearchResult] {
        var resultMap: [String: SearchResult] = [:]

        // Local results first — they have DB references and favorite state
        for result in existing {
            resultMap[deduplicationKey(for: result)] = result
        }

        // Only add remote results that don't already exist locally
        for result in incoming {
            let key = deduplicationKey(for: result)
            if resultMap[key] != nil {
                continue
            }
            resultMap[key] = result
        }

        let ranks = websiteRanks(existing: existing, incoming: incoming)
        var scored = Array(resultMap.values).withoutPodcastsRepeatedAsNews
        for index in scored.indices {
            scored[index].relevanceScore = scorer.score(result: scored[index], intent: intent)
            scored[index].websiteRank = scored[index].type == .video ? nil : ranks[scored[index].id]
        }

        let sorted = sortedOnDevice(scored, by: intent.sortPreference)
        return ranks.isEmpty ? sorted : sortedAsWebsite(sorted)
    }
}

// MARK: - Order

private extension SearchResultMerger {

    /// Positions of two different searches can't be mixed, so the ones just received replace the others.
    func websiteRanks(existing: [SearchResult], incoming: [SearchResult]) -> [String: Int] {
        let source = incoming.contains { $0.websiteRank != nil } ? incoming : existing
        return source.reduce(into: [:]) { ranks, result in
            ranks[result.id] = result.websiteRank
        }
    }

    func sortedOnDevice(_ results: [SearchResult], by preference: SortPreference) -> [SearchResult] {
        switch preference {
        case .recent:
            return results.sorted { $0.pubDate > $1.pubDate }
        case .relevance:
            // The recency boost fades to nothing after a few years, leaving older results tied.
            return results.sorted { ($0.relevanceScore, $0.pubDate) > ($1.relevanceScore, $1.pubDate) }
        }
    }

    /// Results of the website in its own order, with the newest videos spread among them, and then
    /// whatever exists only on the device.
    func sortedAsWebsite(_ results: [SearchResult]) -> [SearchResult] {
        let ranked = results
            .filter { $0.websiteRank != nil }
            .sorted { ($0.websiteRank ?? 0) < ($1.websiteRank ?? 0) }
        var videos = results.filter { $0.type == .video }.sorted { $0.pubDate > $1.pubDate }[...]
        let deviceOnly = results.filter { $0.websiteRank == nil && $0.type != .video }

        var merged: [SearchResult] = []
        for (index, result) in ranked.enumerated() {
            merged.append(result)
            if (index + 1).isMultiple(of: Self.websiteResultsPerVideo), let video = videos.popFirst() {
                merged.append(video)
            }
        }
        return merged + videos + deviceOnly
    }
}

// MARK: - Deduplication

private extension SearchResultMerger {

    func deduplicationKey(for result: SearchResult) -> String {
        switch result.type {
        case .news:
            let postId = result.feedDB?.postId ?? extractId(from: result.id, prefixes: ["news_", "remote_news_"])
            return "news_\(postId)"
        case .podcast:
            let postId = result.podcastDB?.postId ?? extractId(from: result.id, prefixes: ["podcast_", "remote_podcast_"])
            return "podcast_\(postId)"
        case .video:
            let videoId = result.video?.id ?? extractId(from: result.id, prefixes: ["video_", "remote_video_"])
            return "video_\(videoId)"
        }
    }

    func extractId(from id: String, prefixes: [String]) -> String {
        for prefix in prefixes where id.hasPrefix(prefix) {
            return String(id.dropFirst(prefix.count))
        }
        return id
    }
}
