import Foundation
import MacMagazineLibrary
@testable import MacMagazineUILibrary
import Testing

@Suite("CardContentType Accessors")
@MainActor
struct CardContentTypeAccessorTests {
    private let video = CardContentType.video(views: "1.2K", likes: "300", duration: "04:46")
    private let podcast = CardContentType.podcast(duration: "45:00")
    private let news = CardContentType.news(categories: [.reviews], style: .highlight)

    @Test("Should expose duration for video and podcast, empty for news")
    func duration() {
        #expect(video.duration == "04:46")
        #expect(podcast.duration == "45:00")
        #expect(news.duration.isEmpty)
    }

    @Test("Should expose views and likes only for video")
    func viewsAndLikes() {
        #expect(video.views == "1.2K")
        #expect(video.likes == "300")
        #expect(podcast.views == nil)
        #expect(podcast.likes == nil)
        #expect(news.views == nil)
        #expect(news.likes == nil)
    }

    @Test("Should resolve style: glass for media, provided style for news")
    func style() {
        #expect(video.style == .glass)
        #expect(podcast.style == .glass)
        #expect(news.style == .highlight)
        #expect(CardContentType.news(categories: [], style: nil).style == nil)
    }

    @Test("Should map podcast and video to their own category")
    func mediaCategories() {
        #expect(video.categories == [.youtube])
        #expect(podcast.categories == [.podcast])
    }

    @Test("Should provide screen and accessibility names per type")
    func names() {
        let cases: [(CardContentType, String)] = [
            (video, "Vídeo"),
            (podcast, "Podcast"),
            (news, "Notícias")
        ]

        for (type, expected) in cases {
            #expect(type.screenName == expected)
            #expect(type.accessibilityName == expected)
        }
    }
}

@Suite("CardContent Init")
@MainActor
struct CardContentInitTests {

    @Test("Should apply defaults for optional parameters")
    func defaults() {
        let content = CardContent(
            type: .podcast(duration: "10:00"),
            title: "Title",
            pubDate: Date(timeIntervalSince1970: 0),
            artworkUrl: "https://example.com/a.jpg",
            urlToShare: "https://example.com",
            favorite: false,
            favoriteAction: {}
        )

        #expect(content.analytics == nil)
        #expect(content.titleLines == 3)
        #expect(content.author == nil)
        #expect(content.read == false)
        let expectedRatio: CGFloat = 16.0 / 9.0
        #expect(content.aspectRatio == expectedRatio)
        #expect(content.readAction == nil)
    }

    @Test("Should keep the provided values and call the provided actions")
    func customValues() {
        var favoriteCalls = 0
        var readCalls = 0
        let content = CardContent(
            type: .news(categories: [.news], style: nil),
            title: "Title",
            titleLines: 1,
            pubDate: Date(timeIntervalSince1970: 0),
            author: "Ana",
            artworkUrl: "",
            urlToShare: "https://example.com",
            favorite: true,
            read: true,
            aspectRatio: nil,
            favoriteAction: { favoriteCalls += 1 },
            readAction: { readCalls += 1 }
        )

        content.favoriteAction()
        content.readAction?()

        #expect(content.titleLines == 1)
        #expect(content.author == "Ana")
        #expect(content.favorite)
        #expect(content.read)
        #expect(content.aspectRatio == nil)
        #expect(favoriteCalls == 1)
        #expect(readCalls == 1)
    }
}

@Suite("CardContent YouTube Link")
@MainActor
struct CardContentYouTubeLinkTests {
    private func content(urlToShare: String) -> CardContent {
        CardContent(
            type: .video(views: "1", likes: "1", duration: "04:46"),
            title: "Vídeo",
            pubDate: Date(timeIntervalSince1970: 0),
            artworkUrl: "",
            urlToShare: urlToShare,
            favorite: false,
            favoriteAction: {}
        )
    }

    @Test("Should offer the YouTube link for YouTube addresses", arguments: [
        "https://www.youtube.com/watch?v=UGbZni4yguo",
        "https://youtu.be/UGbZni4yguo"
    ])
    func youTubeAddress(address: String) {
        #expect(content(urlToShare: address).youTubeURL?.absoluteString == address)
    }

    @Test("Should not offer the YouTube link for other or empty addresses", arguments: [
        "https://macmagazine.com.br/post/2026/12/22/video/",
        ""
    ])
    func otherAddress(address: String) {
        #expect(content(urlToShare: address).youTubeURL == nil)
    }
}
