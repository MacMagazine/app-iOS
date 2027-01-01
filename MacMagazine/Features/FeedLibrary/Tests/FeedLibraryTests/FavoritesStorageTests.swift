@testable import FeedLibrary
import Foundation
import MacMagazineLibrary
import SwiftData
import Testing

@Suite("Favorites Storage Tests")
@MainActor
struct FavoritesStorageTests {
    private let now = Date.now

    private func makeStorage(_ posts: FeedDB...) throws -> Database {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        posts.forEach { storage.sharedModelContainer.mainContext.insert($0) }
        try storage.sharedModelContainer.mainContext.save()
        return storage
    }

    private func makePost(_ postId: String = "1", favorite: Bool, modifiedAt: Date, read: Bool = false) -> FeedDB {
        FeedDB(
            postId: postId,
            title: "Post \(postId)",
            link: "https://macmagazine.com.br/post/\(postId)/",
            excerpt: "Resumo",
            favorite: favorite,
            favoriteModifiedAt: modifiedAt,
            read: read
        )
    }

    private func posts(in storage: Database) throws -> [FeedDB] {
        try storage.sharedModelContainer.mainContext.fetch(FetchDescriptor<FeedDB>())
    }

    // MARK: - Records

    @Test("Should report favorites and the ones removed recently")
    func reportsFavoritesAndRecentRemovals() throws {
        let storage = try makeStorage(
            makePost("favorite", favorite: true, modifiedAt: .distantPast),
            makePost("removed", favorite: false, modifiedAt: now),
            makePost("removed long ago", favorite: false, modifiedAt: now.addingTimeInterval(-60 * 24 * 60 * 60)),
            makePost("never", favorite: false, modifiedAt: .distantPast)
        )

        #expect(storage.favoriteRecords().map(\.postId) == ["removed", "favorite"])
    }

    @Test("Should limit the list, keeping the latest changes")
    func limitsRecords() throws {
        let storage = try makeStorage()
        for index in 0..<200 {
            let post = makePost("\(index)", favorite: true, modifiedAt: now.addingTimeInterval(Double(-index)))
            storage.sharedModelContainer.mainContext.insert(post)
        }

        let records = storage.favoriteRecords()

        #expect(records.count == Database.maximumFavoriteRecords)
        #expect(records.first?.postId == "0")
    }

    @Test("Should survive being sent to the other device")
    func compressesRecords() throws {
        let records = try makeStorage(makePost(favorite: true, modifiedAt: now)).favoriteRecords()

        let received = try [FavoriteRecord](compressed: records.compressed())

        #expect(received == records)
    }

    @Test("Should refuse data that isn't a list of favorites")
    func refusesInvalidData() {
        #expect(throws: (any Error).self) {
            try [FavoriteRecord](compressed: Data("inválido".utf8))
        }
    }

    // MARK: - Merge

    @Test(
        "Should follow the latest change to the post",
        arguments: [
            (stored: false, storedAge: 60.0, received: true, receivedAge: 0.0, expected: true),
            (stored: true, storedAge: 60.0, received: false, receivedAge: 0.0, expected: false),
            (stored: false, storedAge: 0.0, received: true, receivedAge: 60.0, expected: false),
            (stored: true, storedAge: 0.0, received: false, receivedAge: 60.0, expected: true),
            (stored: false, storedAge: 0.0, received: true, receivedAge: 0.0, expected: true),
            (stored: true, storedAge: 0.0, received: false, receivedAge: 0.0, expected: true)
        ]
    )
    func followsLatestChange(
        stored: Bool, storedAge: Double, received: Bool, receivedAge: Double, expected: Bool
    ) throws {
        let storage = try makeStorage(
            makePost(favorite: stored, modifiedAt: now.addingTimeInterval(-storedAge))
        )
        let record = FavoriteRecord(
            post: makePost(favorite: received, modifiedAt: now.addingTimeInterval(-receivedAge))
        )

        storage.merge(favorites: [record])

        #expect(try posts(in: storage).map(\.favorite) == [expected])
    }

    @Test("Should never change the read status")
    func keepsReadStatus() throws {
        let storage = try makeStorage(
            makePost("read", favorite: false, modifiedAt: .distantPast, read: true),
            makePost("unread", favorite: false, modifiedAt: .distantPast)
        )
        let records = ["read", "unread"].map { FavoriteRecord(post: makePost($0, favorite: true, modifiedAt: now)) }

        storage.merge(favorites: records)

        let posts = try posts(in: storage)
        #expect(posts.map(\.favorite) == [true, true])
        #expect(posts.filter(\.read).map(\.postId) == ["read"])
    }

    @Test("Should store favorites the device doesn't have, but not removed ones")
    func storesMissingFavorites() throws {
        let storage = try makeStorage()
        let records = [
            FavoriteRecord(post: makePost("favorite", favorite: true, modifiedAt: now)),
            FavoriteRecord(post: makePost("removed", favorite: false, modifiedAt: now))
        ]

        storage.merge(favorites: records)

        let post = try #require(try posts(in: storage).first)
        #expect(try posts(in: storage).count == 1)
        #expect(post.title == "Post favorite")
        #expect(post.link == "https://macmagazine.com.br/post/favorite/")
        #expect(!post.read)
    }

    @Test("Should leave both devices with the same favorites, whatever the order")
    func convergesOnBothDevices() throws {
        let phone = try makeStorage(
            makePost("a", favorite: true, modifiedAt: now),
            makePost("b", favorite: false, modifiedAt: now),
            makePost("c", favorite: true, modifiedAt: now)
        )
        let watch = try makeStorage(
            makePost("a", favorite: false, modifiedAt: now.addingTimeInterval(-60)),
            makePost("b", favorite: true, modifiedAt: now.addingTimeInterval(-60))
        )

        let sentByWatch = watch.favoriteRecords()
        watch.merge(favorites: phone.favoriteRecords())
        phone.merge(favorites: sentByWatch)

        let favorites = try [phone, watch].map { try Set(posts(in: $0).filter(\.favorite).map(\.postId)) }
        #expect(favorites == [["a", "c"], ["a", "c"]])
    }

    // MARK: - Removal of old posts

    @Test("Should keep posts removed from favorites until the iPhone knows about it")
    func keepsRecentlyRemovedFavorites() throws {
        let storage = try makeStorage(
            makePost("removed", favorite: false, modifiedAt: now),
            makePost("old", favorite: false, modifiedAt: .distantPast)
        )

        storage.removePosts(notIn: [makePost("new", favorite: false, modifiedAt: .distantPast)], keeping: nil)

        #expect(try posts(in: storage).map(\.postId) == ["removed"])
    }
}
