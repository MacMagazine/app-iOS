import Foundation

/// An offer published by the team on the Mastodon account of MM Ofertas.
public struct OfferFeedItem: Identifiable, Equatable, Sendable {
    public let id: String
    public let title: String
    public let details: String
    public let date: Date
    public let link: URL
    public let imageURL: URL?

    public init(id: String, title: String, details: String, date: Date, link: URL, imageURL: URL? = nil) {
        self.id = id
        self.title = title
        self.details = details
        self.date = date
        self.link = link
        self.imageURL = imageURL
    }
}
