@testable import FeedLibrary
import Foundation
import MacMagazineLibrary
import SwiftData
import Testing

@Suite("Favorites Sync Tests", .serialized)
@MainActor
struct FavoritesSyncTests {
    private final class SessionMock: FavoritesSession {
        var canSend = true
        private(set) var sent = [[FavoriteRecord]]()

        func updateApplicationContext(_ applicationContext: [String: Any]) throws {
            let data = try #require(applicationContext[FavoritesSync.Key.favorites] as? Data)
            sent.append(try [FavoriteRecord](compressed: data))
        }
    }

    private let storage = Database(models: [FeedDB.self], inMemory: true)
    private let session = SessionMock()
    private let sync: FavoritesSync

    init() {
        sync = FavoritesSync(storage: storage, session: session)
        sync.start()
    }

    private var context: ModelContext { storage.sharedModelContainer.mainContext }

    private func insertPost(_ postId: String) throws -> FeedDB {
        let post = FeedDB(postId: postId, title: "Post \(postId)")
        context.insert(post)
        try context.save()
        return post
    }

    /// Lets the tasks scheduled by the saves run.
    private func settle() async {
        for _ in 0..<50 { await Task.yield() }
    }

    @Test("Should send the favorites when a post is marked and unmarked")
    func sendsChanges() async throws {
        let post = try insertPost("1")

        post.toggleFavorite()
        try context.save()
        await settle()
        post.toggleFavorite()
        try context.save()
        await settle()

        #expect(session.sent.compactMap(\.last?.favorite) == [true, false])
    }

    @Test("Should send nothing when what was saved isn't a favorite")
    func ignoresOtherChanges() async throws {
        let post = try insertPost("1")
        post.toggleFavorite()
        try context.save()
        await settle()

        post.markAsRead()
        _ = try insertPost("2")
        await settle()

        #expect(session.sent.count == 1)
    }

    @Test("Should send later when the other app can't be reached now")
    func sendsWhenPossible() async throws {
        session.canSend = false
        let post = try insertPost("1")
        post.toggleFavorite()
        try context.save()
        await settle()
        #expect(session.sent.isEmpty)

        session.canSend = true
        sync.sendIfNeeded()
        await settle()

        #expect(session.sent.map { $0.map(\.postId) } == [["1"]])
    }

    @Test("Should apply the favorites received")
    func appliesReceivedFavorites() async throws {
        let post = try insertPost("1")
        let received = FavoriteRecord(post: FeedDB(postId: "1", favorite: true, favoriteModifiedAt: .now))

        sync.receive(try [received].compressed())

        #expect(post.favorite)
    }

    @Test("Should keep the favorites when what is received is damaged")
    func ignoresDamagedData() async throws {
        let post = try insertPost("1")
        post.toggleFavorite()

        sync.receive(Data("inválido".utf8))

        #expect(post.favorite)
    }
}
