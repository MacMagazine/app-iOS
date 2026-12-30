import Foundation

/// Keeps the latest offers on disk so the feed still has content when Mastodon doesn't answer.
public struct OfferFeedCache: Sendable {
    public let fileURL: URL

    public init(fileURL: URL = .cachesDirectory.appending(path: "offer-feed.json")) {
        self.fileURL = fileURL
    }

    /// Returns the cached offers, or an empty array when the file is missing or can't be decoded.
    public func load() -> [OfferFeedItem] {
        guard let data = try? Data(contentsOf: fileURL),
              let items = try? JSONDecoder().decode([OfferFeedItem].self, from: data) else {
            return []
        }
        return items
    }

    /// Overwrites the cache with the first page of `items`. An empty array is ignored.
    public func save(_ items: [OfferFeedItem]) throws {
        guard !items.isEmpty else { return }
        let data = try JSONEncoder().encode(Array(items.prefix(OfferFeedService.pageSize)))
        try data.write(to: fileURL, options: .atomic)
    }
}
