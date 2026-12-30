import Foundation

/// An offer published by the team on the Mastodon account of MM Ofertas.
public struct OfferFeedItem: Codable, Equatable, Identifiable, Sendable {
    public let id: String
    public let title: String
    public let details: String
    public let date: Date
    public let link: URL
    public let imageURL: URL?

    /// Product name and link in a single text, so no share destination drops one of them.
    public var shareText: String {
        "\(title)\n\(link.absoluteString)"
    }

    public init(id: String, title: String, details: String, date: Date, link: URL, imageURL: URL? = nil) {
        self.id = id
        self.title = title
        self.details = details
        self.date = date
        self.link = link
        self.imageURL = imageURL
    }
}
