import Foundation
import MacMagazineLibrary
import SwiftData

extension Database {
    /// Keeps the list well under the size WatchConnectivity accepts.
    static let maximumFavoriteRecords = 150

    private static let removedFavoriteLifetime: TimeInterval = 30 * 24 * 60 * 60

    /// Posts removed from favorites after this date are still reported, so the other device removes them too.
    static var removedFavoritesCutoff: Date {
        .now.addingTimeInterval(-removedFavoriteLifetime)
    }

    @MainActor
    func favoriteRecords() -> [FavoriteRecord] {
        let cutoff = Self.removedFavoritesCutoff
        var descriptor = FetchDescriptor<FeedDB>(
            predicate: #Predicate { $0.favorite || $0.favoriteModifiedAt > cutoff },
            sortBy: [
                SortDescriptor(\.favoriteModifiedAt, order: .reverse),
                SortDescriptor(\.pubDate, order: .reverse)
            ]
        )
        descriptor.fetchLimit = Self.maximumFavoriteRecords
        let posts = (try? sharedModelContainer.mainContext.fetch(descriptor)) ?? []
        return posts.map(FavoriteRecord.init(post:))
    }

    /// Applies the marks of the other device. The most recent change to each post wins, and the read
    /// status is never touched.
    @MainActor
    func merge(favorites records: [FavoriteRecord]) {
        let ctx = sharedModelContainer.mainContext
        for record in records {
            let postId = record.postId
            let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate { $0.postId == postId })
            guard let stored = try? ctx.fetch(descriptor) else { continue }

            if stored.isEmpty, record.favorite {
                ctx.insert(record.newPost)
            }
            for post in stored where record.isNewer(than: post) {
                post.favorite = record.favorite
                post.favoriteModifiedAt = record.favoriteModifiedAt
            }
        }
        if ctx.hasChanges {
            try? ctx.save()
        }
    }
}

private extension FavoriteRecord {
    /// Favorites from before `favoriteModifiedAt` existed all share the same date, so the mark wins the tie.
    func isNewer(than post: FeedDB) -> Bool {
        favoriteModifiedAt > post.favoriteModifiedAt
            || (favoriteModifiedAt == post.favoriteModifiedAt && favorite && !post.favorite)
    }
}
