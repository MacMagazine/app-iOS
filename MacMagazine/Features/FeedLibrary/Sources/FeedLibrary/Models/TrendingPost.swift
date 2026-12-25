import Foundation
import SwiftData

/// One of the most viewed posts of the week.
///
/// A value type on purpose: the list outlives cache cleanups that delete `FeedDB` rows,
/// and touching a deleted model crashes.
public struct TrendingPost: Identifiable, Equatable, Sendable {
    public let postId: String
    public let title: String
    public let pubDate: Date
    public let author: String
    public let artworkURL: String
    public let link: String
    public let categories: [String]
    public let excerpt: String

    public var id: String { postId }

    public init(
        postId: String,
        title: String,
        pubDate: Date,
        author: String = "",
        artworkURL: String = "",
        link: String = "",
        categories: [String] = [],
        excerpt: String = ""
    ) {
        self.postId = postId
        self.title = title
        self.pubDate = pubDate
        self.author = author
        self.artworkURL = artworkURL
        self.link = link
        self.categories = categories
        self.excerpt = excerpt
    }
}

extension TrendingPost {
    /// Returns the stored post, inserting it first when the news feed hasn't brought it yet,
    /// so favorite and read marks always have a row to live in.
    @MainActor
    public func storedFeed(in context: ModelContext) -> FeedDB {
        let postId = postId
        let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate { $0.postId == postId })
        if let existing = (try? context.fetch(descriptor))?.first {
            return existing
        }

        let feed = FeedDB(
            postId: postId,
            title: title,
            pubDate: pubDate,
            author: author,
            artworkURL: artworkURL,
            link: link,
            categories: categories,
            excerpt: excerpt
        )
        context.insert(feed)
        return feed
    }
}
