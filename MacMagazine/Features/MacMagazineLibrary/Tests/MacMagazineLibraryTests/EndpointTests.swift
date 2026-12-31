import Foundation
import MacMagazineLibrary
import Testing

@Suite("Endpoint Tests")
struct EndpointTests {
    @Test("Without query items the address has no question mark")
    func noQuery() throws {
        #expect(try Endpoint(path: "/mmlive.json").url.absoluteString == "https://macmagazine.com.br/mmlive.json")
    }

    @Test("Another host can be used")
    func otherHost() throws {
        let endpoint = Endpoint(host: "mastodon.social", path: "/api", queryItems: [URLQueryItem(name: "limit", value: "40")])

        #expect(try endpoint.url.absoluteString == "https://mastodon.social/api?limit=40")
    }

    @Test("Special characters are escaped", arguments: [
        ("Apple TV+", "Apple%20TV%2B"),
        ("AT&T", "AT%26T"),
        ("promoção", "promo%C3%A7%C3%A3o"),
        ("100%", "100%25"),
        ("", "")
    ])
    func escaping(term: String, expected: String) throws {
        let endpoint = Endpoint(path: "/feed/", queryItems: [URLQueryItem(name: "s", value: term)])

        #expect(try endpoint.url.absoluteString == "https://macmagazine.com.br/feed/?s=\(expected)")
    }

    @Test("A path without the leading slash is an error, not a crash")
    func invalidPath() {
        #expect(throws: URLError.self) {
            try Endpoint(path: "feed").url
        }
    }
}
