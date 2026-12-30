import FeedLibrary
import Foundation
@testable import SearchLibrary
import Testing

@Suite("RemoteFeedSearchService Classification Tests")
struct RemoteFeedSearchServiceTests {

    // MARK: - Result Type Classification

    @Test("Posts of the video category are articles, not YouTube videos", arguments: ["NewsCategoryMMTV", "Vídeos"])
    func videoCategoryIsNews(category: String) {
        let feed = FeedDB(postId: "1", title: "Article with a video", categories: ["NewsCategoryNews", category])
        #expect(classifyFeed(feed).type == .news)
    }

    @Test("Feed with only news categories is classified as news")
    func newsCategoriesClassifiedAsNews() {
        let feed = FeedDB(
            postId: "3",
            title: "Regular Article",
            categories: ["NewsCategoryNews", "NewsCategoryHighlights"]
        )
        let result = classifyFeed(feed)
        #expect(result.type == .news)
    }

    @Test("Feed with no categories is classified as news")
    func emptyCategoriesClassifiedAsNews() {
        let feed = FeedDB(
            postId: "4",
            title: "Uncategorized Post",
            categories: []
        )
        let result = classifyFeed(feed)
        #expect(result.type == .news)
    }

    @Test("Feed with podcast category but no podcastURL is classified as news")
    func podcastCategoryWithoutURLIsNews() {
        let feed = FeedDB(
            postId: "5",
            title: "Podcast Post",
            categories: ["NewsCategoryPodcast"]
        )
        let result = classifyFeed(feed)
        #expect(result.type == .news)
    }

    // MARK: - Podcast Results

    @Test("PodcastDB results are always classified as podcast")
    func podcastDBAlwaysClassifiedAsPodcast() {
        let podcast = PodcastDB(
            postId: "7",
            title: "Podcast Episode",
            podcastURL: "https://example.com/audio.mp3"
        )
        let result = classifyPodcast(podcast)
        #expect(result.type == .podcast)
    }

    @Test("PodcastDB with empty podcastURL is still classified as podcast")
    func podcastDBWithEmptyURLStillPodcast() {
        let podcast = PodcastDB(
            postId: "8",
            title: "Podcast Without Audio"
        )
        let result = classifyPodcast(podcast)
        #expect(result.type == .podcast)
    }

    // MARK: - Result Data Integrity

    @Test("Feed result preserves postId as result id")
    func feedResultPreservesPostId() {
        let feed = FeedDB(postId: "abc123", title: "Test")
        let result = classifyFeed(feed)
        #expect(result.id == "abc123")
    }

    @Test("Feed result preserves pubDate")
    func feedResultPreservesPubDate() {
        let date = Date(timeIntervalSince1970: 1_000_000)
        let feed = FeedDB(postId: "1", pubDate: date)
        let result = classifyFeed(feed)
        #expect(result.pubDate == date)
    }

    @Test("Feed result carries feedDB reference")
    func feedResultCarriesFeedDB() {
        let feed = FeedDB(postId: "1", title: "Test Article")
        let result = classifyFeed(feed)
        #expect(result.feedDB != nil)
        #expect(result.feedDB?.title == "Test Article")
    }

    @Test("Podcast result carries podcastDB reference")
    func podcastResultCarriesPodcastDB() {
        let podcast = PodcastDB(postId: "1", title: "Test Podcast")
        let result = classifyPodcast(podcast)
        #expect(result.podcastDB != nil)
        #expect(result.podcastDB?.title == "Test Podcast")
    }
}

// MARK: - Helpers

private extension RemoteFeedSearchServiceTests {
    func classifyFeed(_ feed: FeedDB) -> SearchResult {
        feed.toSearchResult()
    }

    func classifyPodcast(_ podcast: PodcastDB) -> SearchResult {
        podcast.toSearchResult()
    }
}
