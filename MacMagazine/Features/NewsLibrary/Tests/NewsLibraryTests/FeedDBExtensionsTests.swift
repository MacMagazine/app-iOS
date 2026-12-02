import FeedLibrary
import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
@testable import NewsLibrary
import StorageLibrary
import SwiftData
import Testing

@Suite("FeedDB Extensions Tests")
@MainActor
struct FeedDBExtensionsTests {

    // MARK: - toCardContent

    @Test("Should map feed fields into card content")
    func toCardContentMapsFields() {
        let date = Date(timeIntervalSince1970: 1_700_000_000)
        let feed = makeFeed(
            title: "Hello",
            author: "Ana",
            pubDate: date,
            link: "https://macmagazine.com.br/post",
            categories: ["NewsCategoryReviews", "NewsCategoryNews"],
            favorite: true,
            read: true
        )

        let content = feed.toCardContent(using: nil, analytics: nil, screen: nil, style: .glass)

        #expect(content.title == "Hello")
        #expect(content.author == "Ana")
        #expect(content.pubDate == date)
        #expect(content.urlToShare == "https://macmagazine.com.br/post")
        #expect(content.artworkUrl == feed.artworkURL)
        #expect(content.favorite)
        #expect(content.read)
        #expect(content.titleLines == 3)
        guard case let .news(categories, style) = content.type else {
            Issue.record("Expected .news content type")
            return
        }
        #expect(categories == [.reviews, .news])
        #expect(style == .glass)
    }

    @Test("Should honor custom aspect ratio and title lines")
    func toCardContentCustomLayout() {
        let content = makeFeed().toCardContent(
            using: nil,
            analytics: nil,
            screen: nil,
            style: nil,
            aspectRatio: 1,
            titleLines: 5
        )

        #expect(content.aspectRatio == 1)
        #expect(content.titleLines == 5)
    }

    // MARK: - Actions

    @Test("Should toggle favorite when favoriteAction runs with a context")
    func favoriteActionToggles() {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let feed = makeFeed()
        storage.context.insert(feed)

        feed.toCardContent(using: storage.context, analytics: nil, screen: nil, style: nil).favoriteAction()

        #expect(feed.favorite)
    }

    @Test("Should toggle read when readAction runs with a context")
    func readActionToggles() {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let feed = makeFeed()
        storage.context.insert(feed)

        feed.toCardContent(using: storage.context, analytics: nil, screen: nil, style: nil).readAction?()

        #expect(feed.read)
    }

    @Test("Should do nothing when actions run without a context")
    func actionsWithoutContext() {
        let feed = makeFeed()
        let content = feed.toCardContent(using: nil, analytics: nil, screen: nil, style: nil)

        content.favoriteAction()
        content.readAction?()

        #expect(feed.favorite == false)
        #expect(feed.read == false)
    }
}

// MARK: - Helpers

private func makeFeed(
    title: String = "Title",
    author: String? = nil,
    pubDate: Date = Date(),
    link: String = "https://example.com",
    categories: [String] = [],
    favorite: Bool = false,
    read: Bool = false
) -> FeedDB {
    FeedDB(
        postId: UUID().uuidString,
        title: title,
        pubDate: pubDate,
        author: author,
        artworkURL: "https://example.com/image.jpg",
        link: link,
        categories: categories,
        favorite: favorite,
        read: read
    )
}
