import FeedLibrary
import Foundation
@testable import SearchLibrary
import Testing
import YouTubeLibrary

@Suite("SearchResult Tests")
struct SearchResultTests {

    @Test("Should map FeedDB to a news result")
    func feedToSearchResult() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let feed = FeedDB(postId: "feed-1", title: "T", pubDate: date)

        let result = feed.toSearchResult(relevanceScore: 0.7)

        #expect(result.id == "feed-1")
        #expect(result.type == .news)
        #expect(result.pubDate == date)
        #expect(result.relevanceScore == 0.7)
        #expect(result.feedDB === feed)
        #expect(result.podcastDB == nil)
        #expect(result.videoDB == nil)
    }

    @Test("Should map PodcastDB to a podcast result")
    func podcastToSearchResult() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let podcast = PodcastDB(postId: "pod-1", title: "T", pubDate: date)

        let result = podcast.toSearchResult()

        #expect(result.id == "pod-1")
        #expect(result.type == .podcast)
        #expect(result.pubDate == date)
        #expect(result.relevanceScore == 0)
        #expect(result.podcastDB === podcast)
        #expect(result.feedDB == nil)
        #expect(result.videoDB == nil)
    }

    @Test("Should map VideoDB to a video result using its parsed publication date")
    func videoToSearchResult() {
        let video = VideoDB(
            artworkURL: "",
            current: 0,
            duration: "01:00",
            favorite: false,
            likes: "0",
            pubDate: "2021-02-17T20:45:21Z",
            title: "T",
            videoId: "vid-1",
            views: "0"
        )

        let result = video.toSearchResult(relevanceScore: 1)

        #expect(result.id == "vid-1")
        #expect(result.type == .video)
        #expect(result.pubDate == video.pubDate.toDate())
        #expect(result.relevanceScore == 1)
        #expect(result.videoDB === video)
        #expect(result.feedDB == nil)
        #expect(result.podcastDB == nil)
    }
}
