import FeedLibrary
import Foundation
@testable import SearchLibrary
import Testing
import VideosLibrary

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
        #expect(result.video == nil)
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
        #expect(result.video == nil)
    }

    @Test("Should map a video to a video result")
    func videoToSearchResult() {
        let video = Video(id: "vid-1", title: "T", pubDate: Date(timeIntervalSince1970: 1_000), duration: "01:00")

        let result = video.toSearchResult(relevanceScore: 1)

        #expect(result.id == "vid-1")
        #expect(result.type == .video)
        #expect(result.pubDate == video.pubDate)
        #expect(result.relevanceScore == 1)
        #expect(result.video == video)
        #expect(result.feedDB == nil)
        #expect(result.podcastDB == nil)
    }
}
