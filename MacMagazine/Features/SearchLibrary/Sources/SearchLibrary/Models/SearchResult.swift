import FeedLibrary
import Foundation
import VideosLibrary

enum SearchResultType: Sendable {
    case news
    case podcast
    case video
}

struct SearchResult: Identifiable {
    let id: String
    let type: SearchResultType
    let pubDate: Date
    var relevanceScore: Double
    /// Position in the search of the website, which knows the whole text of every post and puts the
    /// best match first. Videos and what was found only on the device have none.
    var websiteRank: Int?
    let feedDB: FeedDB?
    let podcastDB: PodcastDB?
    let video: Video?

    init(
        id: String,
        type: SearchResultType,
        pubDate: Date,
        relevanceScore: Double,
        feedDB: FeedDB? = nil,
        podcastDB: PodcastDB? = nil,
        video: Video? = nil
    ) {
        self.id = id
        self.type = type
        self.pubDate = pubDate
        self.relevanceScore = relevanceScore
        self.feedDB = feedDB
        self.podcastDB = podcastDB
        self.video = video
    }
}

extension FeedDB {
    func toSearchResult(relevanceScore: Double = 0) -> SearchResult {
        SearchResult(
            id: postId,
            type: .news,
            pubDate: pubDate,
            relevanceScore: relevanceScore,
            feedDB: self
        )
    }
}

extension PodcastDB {
    func toSearchResult(relevanceScore: Double = 0) -> SearchResult {
        SearchResult(
            id: postId,
            type: .podcast,
            pubDate: pubDate,
            relevanceScore: relevanceScore,
            podcastDB: self
        )
    }
}

extension Video {
    func toSearchResult(relevanceScore: Double = 0) -> SearchResult {
        SearchResult(
            id: id,
            type: .video,
            pubDate: pubDate,
            relevanceScore: relevanceScore,
            video: self
        )
    }
}

extension [SearchResult] {
    /// An episode among the highlights is stored as news and as podcast, with the same id. Lists
    /// can't draw two items with the same id and leave a gap in place of one of them.
    var withoutPodcastsRepeatedAsNews: [SearchResult] {
        let podcastIds = Set(filter { $0.type == .podcast }.map(\.id))
        return filter { $0.type != .news || !podcastIds.contains($0.id) }
    }
}
