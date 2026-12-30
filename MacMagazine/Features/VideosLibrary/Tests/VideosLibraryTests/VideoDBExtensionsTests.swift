import Foundation
import MacMagazineUILibrary
import StorageLibrary
import SwiftData
import Testing
@testable import VideosLibrary
import YouTubeLibrary

@Suite("VideoDB Extensions Tests")
@MainActor
struct VideoDBExtensionsTests {

    // MARK: - toCardContent

    @Test("Should build video card content with formatted stats and share URL")
    func toCardContentMapsFields() {
        let video = makeVideo(videoId: "abc123", views: "1234567", likes: "8900", duration: "04:46")

        let content = video.toCardContent(using: nil, analytics: nil)

        guard case let .video(views, likes, duration) = content.type else {
            Issue.record("Expected .video content type")
            return
        }
        #expect(views == (1_234_567).formatted(.number))
        #expect(likes == (8_900).formatted(.number))
        #expect(duration == "04:46")
        #expect(content.title == video.title)
        #expect(content.artworkUrl == video.artworkURL)
        #expect(content.urlToShare == "https://www.youtube.com/watch?v=abc123")
        #expect(content.favorite == false)
    }

    @Test("Should fall back to zero when views or likes are not numeric")
    func toCardContentNonNumericStats() {
        let video = makeVideo(views: "n/a", likes: "")

        let content = video.toCardContent(using: nil, analytics: nil)

        guard case let .video(views, likes, _) = content.type else {
            Issue.record("Expected .video content type")
            return
        }
        #expect(views == (0).formatted(.number))
        #expect(likes == (0).formatted(.number))
    }

    @Test("Should toggle favorite and bump modifiedAt when favoriteAction runs")
    func favoriteActionTogglesFavorite() {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        let past = Date(timeIntervalSince1970: 1_000)
        let video = makeVideo(modifiedAt: past)
        storage.context.insert(video)

        video.toCardContent(using: storage.context, analytics: nil).favoriteAction()

        #expect(video.favorite == true)
        #expect(video.modifiedAt > past)
    }

    @Test("Should leave the video untouched when favoriteAction has no context")
    func favoriteActionWithoutContext() {
        let video = makeVideo()

        video.toCardContent(using: nil, analytics: nil).favoriteAction()

        #expect(video.favorite == false)
    }

    @Test("Should give the card the playback progress")
    func toCardContentProgress() {
        #expect(makeVideo().toCardContent(using: nil, analytics: nil).playbackProgress == nil)
        #expect(makeVideo(current: 30).toCardContent(using: nil, analytics: nil).playbackProgress?.fraction == 0.5)
    }

    // MARK: - deleteNonFavorites

    @Test("Should delete only non-favorite videos")
    func deleteNonFavoritesKeepsFavorites() throws {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        storage.context.insert(makeVideo(videoId: "keep", favorite: true))
        storage.context.insert(makeVideo(videoId: "drop1"))
        storage.context.insert(makeVideo(videoId: "drop2"))
        try storage.context.save()

        VideoDB.deleteNonFavorites(using: storage.context)

        let remaining = try storage.context.fetch(FetchDescriptor<VideoDB>())
        #expect(remaining.map(\.videoId) == ["keep"])
    }

    @Test("Should not crash when deleting non-favorites without a context")
    func deleteNonFavoritesWithoutContext() {
        VideoDB.deleteNonFavorites(using: nil)
    }

    // MARK: - clearFavorites

    @Test("Should unfavorite only the given videos and keep them stored")
    func clearFavoritesKeepsVideos() throws {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        let past = Date(timeIntervalSince1970: 1_000)
        let listed = makeVideo(videoId: "listed", favorite: true, modifiedAt: past)
        let other = makeVideo(videoId: "other", favorite: true, modifiedAt: past)
        [listed, other].forEach { storage.context.insert($0) }

        VideoDB.clearFavorites(in: [listed], using: storage.context)

        #expect(try storage.context.fetch(FetchDescriptor<VideoDB>()).count == 2)
        #expect(listed.favorite == false)
        #expect(listed.modifiedAt > past)
        #expect(other.favorite == true)
        #expect(other.modifiedAt == past)
    }

    // MARK: - deduplicate

    @Test("Should keep only the most recently modified record per videoId")
    func deduplicateKeepsNewest() throws {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        let old = makeVideo(videoId: "dup", title: "old", modifiedAt: Date(timeIntervalSince1970: 100))
        let newest = makeVideo(videoId: "dup", title: "newest", modifiedAt: Date(timeIntervalSince1970: 300))
        let middle = makeVideo(videoId: "dup", title: "middle", modifiedAt: Date(timeIntervalSince1970: 200))
        let unique = makeVideo(videoId: "solo", title: "solo")
        [old, newest, middle, unique].forEach { storage.context.insert($0) }
        try storage.context.save()

        VideoDB.deduplicate(using: storage.context)

        let remaining = try storage.context.fetch(FetchDescriptor<VideoDB>())
        #expect(remaining.count == 2)
        #expect(Set(remaining.map(\.title)) == ["newest", "solo"])
    }

    @Test("Should keep the playback position saved only in an older duplicate")
    func deduplicateKeepsProgress() throws {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        storage.context.insert(makeVideo(videoId: "dup", current: 42, modifiedAt: Date(timeIntervalSince1970: 100)))
        storage.context.insert(makeVideo(videoId: "dup", modifiedAt: Date(timeIntervalSince1970: 200)))
        storage.context.insert(makeVideo(videoId: "both", current: 42, modifiedAt: Date(timeIntervalSince1970: 100)))
        storage.context.insert(makeVideo(videoId: "both", current: 7, modifiedAt: Date(timeIntervalSince1970: 200)))
        try storage.context.save()

        VideoDB.deduplicate(using: storage.context)

        let remaining = try storage.context.fetch(FetchDescriptor<VideoDB>())
        #expect(remaining.count == 2)
        #expect(remaining.first { $0.videoId == "dup" }?.current == 42)
        #expect(remaining.first { $0.videoId == "both" }?.current == 7)
    }

    @Test("Should leave distinct videos alone when deduplicating")
    func deduplicateNoDuplicates() throws {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        storage.context.insert(makeVideo(videoId: "a"))
        storage.context.insert(makeVideo(videoId: "b"))
        try storage.context.save()

        VideoDB.deduplicate(using: storage.context)

        #expect(try storage.context.fetch(FetchDescriptor<VideoDB>()).count == 2)
    }

    @Test("Should not crash when deduplicating without a context")
    func deduplicateWithoutContext() {
        VideoDB.deduplicate(using: nil)
    }
}

// MARK: - Helpers

private func makeVideo(
    videoId: String = "id",
    title: String = "Title",
    current: Double = 0,
    favorite: Bool = false,
    views: String = "10",
    likes: String = "5",
    duration: String = "01:00",
    modifiedAt: Date = Date()
) -> VideoDB {
    VideoDB(
        artworkURL: "https://example.com/\(videoId).jpg",
        current: current,
        duration: duration,
        favorite: favorite,
        likes: likes,
        pubDate: "2021-02-17T20:45:21Z",
        title: title,
        videoId: videoId,
        views: views,
        modifiedAt: modifiedAt
    )
}
