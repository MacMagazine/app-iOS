@testable import FeedLibrary
import Foundation
import Testing

@Suite("PostPermalink Tests")
struct PostPermalinkTests {

    @Test(
        "Should resolve every variation of a post link to the same address",
        arguments: [
            "https://macmagazine.com.br/post/2020/10/30/apple-one/",
            "https://macmagazine.com.br/post/2020/10/30/apple-one",
            "http://www.macmagazine.com.br/post/2020/10/30/apple-one/",
            "https://macmagazine.com.br/post/2020/10/30/apple-one/?utm_source=app#preco"
        ]
    )
    func resolvesVariations(link: String) throws {
        let url = try #require(URL(string: link))
        let sut = try #require(PostPermalink(url: url))

        #expect(sut.path == "/post/2020/10/30/apple-one/")
        #expect(sut.year == "2020")
        #expect(sut.month == "10")
        #expect(sut.day == "30")
    }

    @Test(
        "Should reject addresses that are not posts",
        arguments: [
            "https://macmagazine.com.br/",
            "https://macmagazine.com.br/ofertas/",
            "https://macmagazine.com.br/sobre/apple-watch/",
            "https://macmagazine.com.br/post/2020/10/30/",
            "https://macmagazine.com.br/wp-content/uploads/2026/12/foto.jpg",
            "https://example.com/post/2020/10/30/apple-one/"
        ]
    )
    func rejectsOtherPages(link: String) throws {
        let url = try #require(URL(string: link))

        #expect(PostPermalink(url: url) == nil)
    }

    @Test("Should not match a post whose slug only starts the same way")
    func matchesWholeSlug() throws {
        let url = try #require(URL(string: "https://macmagazine.com.br/post/2020/10/30/apple-one"))
        let sut = try #require(PostPermalink(url: url))

        #expect(sut.matches("https://macmagazine.com.br/post/2020/10/30/apple-one/"))
        #expect(!sut.matches("https://macmagazine.com.br/post/2020/10/30/apple-one-chega-ao-brasil/"))
    }
}
