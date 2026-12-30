@testable import FeedLibrary
import Testing

@Suite("Reading Activity Tests")
struct ReadingActivityTests {
    @Test("Should offer the address of the post")
    func acceptsWebAddress() {
        let link = "https://macmagazine.com.br/post/2026/12/27/exemplo/"

        #expect(ReadingActivity.webpageURL(for: link)?.absoluteString == link)
    }

    @Test("Should refuse addresses Handoff doesn't accept", arguments: ["", "macmagazine://news/post/1", "/post/1"])
    func refusesOtherAddresses(link: String) {
        #expect(ReadingActivity.webpageURL(for: link) == nil)
    }
}
