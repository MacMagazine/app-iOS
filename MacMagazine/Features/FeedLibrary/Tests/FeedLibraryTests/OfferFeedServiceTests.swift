@testable import FeedLibrary
import Foundation
import Testing

@Suite("Offer feed service")
struct OfferFeedServiceTests {
    private func status(id: String = "1", content: String, card: String = "null") -> String {
        #"{"id":"\#(id)","created_at":"2026-12-22T21:03:03.000Z","content":"\#(content)","card":\#(card)}"#
    }

    private let offer = #"<p>iPhone Duo &amp; capa<br />De R$10 por R$8</p>"#
        + #"<p><a href=\"https://mcmgz.in/abc\" rel=\"nofollow\"><span class=\"invisible\">https://</span>"#
        + #"<span>mcmgz.in/abc</span></a></p>"#

    private func parse(_ statuses: [String]) throws -> OfferFeedPage {
        try OfferFeedService.parse(Data("[\(statuses.joined(separator: ","))]".utf8))
    }

    @Test("Splits title, details and link")
    func parsesOffer() throws {
        let item = try #require(try parse([status(content: offer)]).items.first)

        #expect(item.title == "iPhone Duo & capa")
        #expect(item.details == "De R$10 por R$8")
        #expect(item.link.absoluteString == "https://mcmgz.in/abc")
        #expect(item.imageURL == nil)
    }

    @Test("Shares the product name together with the link")
    func shareText() throws {
        let item = try #require(try parse([status(content: offer)]).items.first)

        #expect(item.shareText == "iPhone Duo & capa\nhttps://mcmgz.in/abc")
    }

    @Test("Uses the link preview image when there is one")
    func parsesImage() throws {
        let page = try parse([status(content: offer, card: #"{"image":"https://files.example/a.png"}"#)])

        #expect(page.items.first?.imageURL?.absoluteString == "https://files.example/a.png")
    }

    @Test("Ignores posts without a store link, including hashtags")
    func skipsPostsWithoutLink() throws {
        let content = #"<p>Bom dia <a href=\"https://mastodon.social/tags/x\" class=\"mention hashtag\">#x</a></p>"#

        #expect(try parse([status(content: content)]).items.isEmpty)
    }

    @Test("Only a full page has older posts to load")
    func paging() throws {
        let full = (1...OfferFeedService.pageSize).map { status(id: "\($0)", content: offer) }

        #expect(try parse(full).nextMaxID == "\(OfferFeedService.pageSize)")
        #expect(try parse([status(content: offer)]).nextMaxID == nil)
        #expect(try parse([]).items.isEmpty)
    }

    @Test("Invalid data throws")
    func invalidData() {
        #expect(throws: (any Error).self) {
            try OfferFeedService.parse(Data("{}".utf8))
        }
    }

    @Test("Older posts are requested with max_id")
    func endpoint() throws {
        let url = try OfferFeedService.endpoint(olderThan: "99").url.absoluteString

        #expect(url.hasPrefix("https://mastodon.social/api/v1/accounts/110413164839657128/statuses?"))
        #expect(url.contains("max_id=99"))
    }
}
