import AnalyticsLibrary
import FeedLibrary
import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
import NetworkLibrary
import StorageLibrary

@MainActor
@Observable
public final class LinkedPostManager: LinkedPostManaging {
    enum FavoriteError: Error {
        case postNotFound
    }

    private var pendingFavorites: [String: Bool] = [:]

    private let storage: Database
    private let feedService: FeedViewModel
    private let analytics: AnalyticsManager?

    public init(
        storage: Database,
        analytics: AnalyticsManager? = nil,
        network: Network? = nil
    ) {
        self.storage = storage
        self.analytics = analytics
        self.feedService = FeedViewModel(network: network, storage: storage)
    }

    public func title(for url: URL) -> String? {
        PostPermalink(url: url).flatMap(storedPost)?.title
    }

    public func isFavorite(_ url: URL) -> Bool? {
        guard let permalink = PostPermalink(url: url) else { return nil }
        return pendingFavorites[permalink.path] ?? storedPost(at: permalink)?.favorite ?? false
    }

    /// Posts not stored yet are downloaded first. Meanwhile the choice stays in `pendingFavorites`,
    /// so the button answers right away and a second tap can still undo it.
    public func toggleFavorite(_ url: URL) async throws {
        guard let permalink = PostPermalink(url: url) else { return }

        if let pending = pendingFavorites[permalink.path] {
            pendingFavorites[permalink.path] = !pending
            return
        }
        if let post = storedPost(at: permalink) {
            toggleFavorite(of: post)
            return
        }

        pendingFavorites[permalink.path] = true
        defer { pendingFavorites[permalink.path] = nil }

        guard let post = try await feedService.storePost(at: permalink) else {
            throw FavoriteError.postNotFound
        }
        post.markAsRead()
        if pendingFavorites[permalink.path] != post.favorite {
            toggleFavorite(of: post)
        }
    }

    @discardableResult
    public func markAsRead(_ url: URL) -> Bool {
        guard let post = PostPermalink(url: url).flatMap(storedPost) else { return false }
        post.markAsRead()
        try? storage.sharedModelContainer.mainContext.save()
        return true
    }
}

private extension LinkedPostManager {
    func storedPost(at permalink: PostPermalink) -> FeedDB? {
        FeedDB.post(at: permalink, using: storage.sharedModelContainer.mainContext)
    }

    func toggleFavorite(of post: FeedDB) {
        post.toggleFavorite()
        try? storage.sharedModelContainer.mainContext.save()
        analytics?.track(.buttonTap(
            buttonId: AnalyticsConstants.ButtonID.newsFavorite.id,
            screen: AnalyticsConstants.Screen.news.name
        ))
    }
}
