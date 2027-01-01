import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import Testing
@testable import VideosLibrary

@Suite("VideoDB Extensions Tests")
@MainActor
struct VideoDBExtensionsTests {

    // MARK: - Schema

    /// These names are the ones of the records on devices and in iCloud since version 5.
    @Test("Should keep the names used up to version 5.1.4, or the favorites are lost")
    func schema() throws {
        let entity = try #require(Schema([VideoDB.self]).entities.first)

        #expect(entity.name == "VideoDB")
        #expect(entity.attributes.map(\.name).sorted() == [
            "artworkURL", "current", "duration", "favorite", "likes",
            "modifiedAt", "pubDate", "title", "videoId", "views"
        ])
    }

    @Test("Should turn a video into a record and back")
    func roundTrip() {
        let video = makeVideo(id: "abc", title: "A", duration: "04:46", views: 1_234, likes: 56)

        let record = VideoDB(video, modifiedAt: Date())

        #expect(record.pubDate == "2020-09-13T12:26:40Z")
        #expect(record.views == "1234")
        #expect(!record.favorite)
        #expect(record.current == 0)
        #expect(record.video == video)
    }

    // MARK: - toCardContent

    @Test("Should build video card content with formatted stats and share URL")
    func toCardContentMapsFields() {
        let video = makeVideo(id: "abc123", duration: "04:46", views: 1_234_567, likes: 8_900)

        let content = video.toCardContent(record: nil, using: nil, analytics: nil)

        guard case let .video(views, likes, duration) = content.type else {
            Issue.record("Expected .video content type")
            return
        }
        #expect(views == (1_234_567).formatted(.number))
        #expect(likes == (8_900).formatted(.number))
        #expect(duration == "04:46")
        #expect(content.title == video.title)
        #expect(content.pubDate == video.pubDate)
        #expect(content.artworkUrl == video.artworkURL)
        #expect(content.urlToShare == "https://www.youtube.com/watch?v=abc123")
        #expect(content.favorite == false)
        #expect(content.playbackProgress == nil)
    }

    @Test("Should favorite the video from its card")
    func favoriteAction() throws {
        let context = makeContext()
        let video = makeVideo(id: "a")

        video.toCardContent(record: nil, using: context, analytics: nil).favoriteAction()

        let record = try #require(SavedVideos(context: context).record(of: "a"))
        #expect(video.toCardContent(record: record, using: context, analytics: nil).favorite)
    }

    @Test("Should give the card the playback progress")
    func toCardContentProgress() {
        let content = makeVideo().toCardContent(record: makeRecord(current: 30), using: nil, analytics: nil)

        #expect(content.playbackProgress?.fraction == 0.5)
    }

    // MARK: - deleteNonFavorites

    @Test("Should delete only non-favorite videos")
    func deleteNonFavoritesKeepsFavorites() throws {
        let storage = Database(models: [VideoDB.self], inMemory: true)
        storage.context.insert(makeRecord(videoId: "keep", favorite: true))
        storage.context.insert(makeRecord(videoId: "drop1"))
        storage.context.insert(makeRecord(videoId: "drop2"))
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
        let listed = makeRecord(videoId: "listed", favorite: true, modifiedAt: past)
        let other = makeRecord(videoId: "other", favorite: true, modifiedAt: past)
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
        let old = makeRecord(videoId: "dup", title: "old", modifiedAt: Date(timeIntervalSince1970: 100))
        let newest = makeRecord(videoId: "dup", title: "newest", modifiedAt: Date(timeIntervalSince1970: 300))
        let middle = makeRecord(videoId: "dup", title: "middle", modifiedAt: Date(timeIntervalSince1970: 200))
        let unique = makeRecord(videoId: "solo", title: "solo")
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
        storage.context.insert(makeRecord(videoId: "dup", current: 42, modifiedAt: Date(timeIntervalSince1970: 100)))
        storage.context.insert(makeRecord(videoId: "dup", modifiedAt: Date(timeIntervalSince1970: 200)))
        storage.context.insert(makeRecord(videoId: "both", current: 42, modifiedAt: Date(timeIntervalSince1970: 100)))
        storage.context.insert(makeRecord(videoId: "both", current: 7, modifiedAt: Date(timeIntervalSince1970: 200)))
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
        storage.context.insert(makeRecord(videoId: "a"))
        storage.context.insert(makeRecord(videoId: "b"))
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

private func makeRecord(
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
