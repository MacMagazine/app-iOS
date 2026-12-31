import Foundation

/// A video of the channel, as published in the catalog.
public struct Video: Identifiable, Hashable, Sendable {
    public let id: String
    public let title: String
    public let pubDate: Date
    /// Formatted duration, such as "04:13" or "01:02:30".
    public let duration: String
    public let views: Int
    public let likes: Int
    public let artworkURL: String

    public init(
        id: String,
        title: String,
        pubDate: Date,
        duration: String,
        views: Int = 0,
        likes: Int = 0,
        artworkURL: String = ""
    ) {
        self.id = id
        self.title = title
        self.pubDate = pubDate
        self.duration = duration
        self.views = views
        self.likes = likes
        self.artworkURL = artworkURL
    }
}

public extension Video {
    var url: String { "https://www.youtube.com/watch?v=\(id)" }
}
