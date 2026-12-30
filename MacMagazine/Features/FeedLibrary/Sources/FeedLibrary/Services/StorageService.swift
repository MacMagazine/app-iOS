import Foundation
import MacMagazineLibrary
import StorageLibrary
import SwiftData

// MARK: - Feed -

extension Database {
    @MainActor
    func save(feed: [FeedDB]) {
        let ctx = sharedModelContainer.mainContext
        feed.forEach {
            _ = save(feed: $0, in: ctx)
        }
        FeedDB.deduplicate(using: ctx)
    }

    @MainActor
    @discardableResult
    func save(feed: FeedDB) -> FeedDB {
        save(feed: feed, in: sharedModelContainer.mainContext)
    }

    /// Deletes every post outside the given list, except `openPostId`, favorites and the posts removed
    /// from favorites recently, which the iPhone may not know about yet.
    @MainActor
    func removePosts(notIn feed: [FeedDB], keeping openPostId: String?) {
        guard !feed.isEmpty else { return }

        let ctx = sharedModelContainer.mainContext
        let postIds = Set(feed.map(\.postId))
        let cutoff = Self.removedFavoritesCutoff
        let descriptor = FetchDescriptor<FeedDB>(
            predicate: #Predicate { !$0.favorite && $0.favoriteModifiedAt <= cutoff }
        )

        guard let stored = try? ctx.fetch(descriptor) else { return }
        for post in stored where !postIds.contains(post.postId) && post.postId != openPostId {
            ctx.delete(post)
        }
        try? ctx.save()
    }

    /// Saves category-specific fetch results and reconciles stale category membership.
    ///
    /// Each group's synthetic category key (`NewsCategory.filterKey`) is added to matching posts
    /// as usual, then removed from any locally stored post whose `pubDate` falls inside the
    /// group's fetched date range but which the fetch no longer returned - covering the case
    /// where the server removed a post from that category (e.g. a de-highlighted post).
    ///
    /// Reconciliation runs only after every group is saved: the site's feeds are cached
    /// independently, so a stale cached feed can still list a post's old categories and would
    /// otherwise put them back right after the category's own fresh feed removed them.
    @MainActor
    func save(feed groups: [(category: NewsCategory, posts: [FeedDB])]) {
        let ctx = sharedModelContainer.mainContext
        for group in groups {
            group.posts.forEach {
                _ = save(feed: $0, in: ctx)
            }
        }
        for group in groups {
            reconcile(category: group.category, fetched: group.posts, in: ctx)
        }
        removeDeletedPosts(groups: groups, in: ctx)
        FeedDB.deduplicate(using: ctx)
    }

    @MainActor
    private func save(feed: FeedDB, in ctx: ModelContext) -> FeedDB {
        let postId = feed.postId
        let predicate = #Predicate<FeedDB> { $0.postId == postId }
        let descriptor = FetchDescriptor(predicate: predicate)

        if let existing = (try? ctx.fetch(descriptor))?.first {
            existing.title = feed.title
            existing.subtitle = feed.subtitle
            existing.pubDate = feed.pubDate
            existing.author = feed.author
            existing.artworkURL = feed.artworkURL
            existing.link = feed.link
            existing.categories = Array(Set(existing.categories + feed.categories))
            existing.excerpt = feed.excerpt
            existing.fullContent = feed.fullContent
        } else {
            ctx.insert(feed)
        }

        try? ctx.save()
        return feed
    }

    /// Categories whose membership is reconciled (added and removed) on each fetch.
    ///
    /// `.news` is excluded: it represents the unfiltered feed, so removal has no meaning there
    /// and its date window is the widest, making false-positive removals most likely.
    private static let reconcilableCategories: Set<NewsCategory> = [
        .highlights, .appletv, .reviews, .tutorials, .rumors, .offers
    ]

    @MainActor
    private func reconcile(category: NewsCategory, fetched: [FeedDB], in ctx: ModelContext) {
        guard Self.reconcilableCategories.contains(category),
              let windowStart = fetched.map(\.pubDate).min(),
              let windowEnd = fetched.map(\.pubDate).max() else { return }

        let markers = Self.membershipMarkers(for: category)
        let fetchedIds = Set(fetched.map(\.postId))
        let descriptor = FetchDescriptor<FeedDB>(
            predicate: #Predicate { $0.pubDate >= windowStart && $0.pubDate <= windowEnd }
        )

        guard let candidates = try? ctx.fetch(descriptor) else { return }
        let stale = candidates.filter { post in
            !fetchedIds.contains(post.postId) && post.categories.contains { markers.contains($0) }
        }
        guard !stale.isEmpty else { return }

        for post in stale {
            post.categories.removeAll { markers.contains($0) }
            post.modifiedAt = Date()
        }
        try? ctx.save()
    }

    /// Category strings that mark a post as a member of `category`.
    ///
    /// `Destaques` is a real WordPress category, so its plain name arrives in every post's XML and
    /// `[String].toNewsCategory` treats it exactly like the synthetic key when picking the card
    /// layout. It has to be removed together with the key, and also when it is all that is left
    /// from versions that only removed the key. The offers tag also arrives in the XML and marks the
    /// post as an offer by itself. Other categories' plain names come from tags or categories that
    /// do not map one to one to their feeds, so only their keys are managed.
    private static func membershipMarkers(for category: NewsCategory) -> Set<String> {
        switch category {
        case .highlights: [category.filterKey, category.rawValue]
        case .offers: [category.filterKey, FeedDB.offersTag]
        default: [category.filterKey]
        }
    }

    /// Deletes locally stored posts that the server no longer publishes.
    ///
    /// The `.news` group is the unfiltered feed, so any stored post whose `pubDate` falls inside
    /// its fetched date range but which no group returned was removed from the site. Posts outside
    /// the range (older pages not loaded yet) and empty results are left untouched.
    @MainActor
    private func removeDeletedPosts(groups: [(category: NewsCategory, posts: [FeedDB])], in ctx: ModelContext) {
        guard let news = groups.first(where: { $0.category == .news }),
              let windowStart = news.posts.map(\.pubDate).min(),
              let windowEnd = news.posts.map(\.pubDate).max() else { return }

        let fetchedIds = Set(groups.flatMap { $0.posts.map(\.postId) })
        let descriptor = FetchDescriptor<FeedDB>(
            predicate: #Predicate { $0.pubDate >= windowStart && $0.pubDate <= windowEnd }
        )

        guard let candidates = try? ctx.fetch(descriptor) else { return }
        let removed = candidates.filter { !fetchedIds.contains($0.postId) }
        guard !removed.isEmpty else { return }

        removed.forEach { ctx.delete($0) }
        try? ctx.save()
    }
}

// MARK: - Podcast -

extension Database {
    @MainActor
    func save(podcast: [PodcastDB]) {
        let ctx = sharedModelContainer.mainContext
        podcast.forEach {
            _ = save(podcast: $0, in: ctx)
        }
        PodcastDB.deduplicate(using: ctx)
    }

    @MainActor
    @discardableResult
    func save(podcast: PodcastDB) -> PodcastDB {
        save(podcast: podcast, in: sharedModelContainer.mainContext)
    }

    @MainActor
    private func save(podcast: PodcastDB, in ctx: ModelContext) -> PodcastDB {
        let postId = podcast.postId
        let predicate = #Predicate<PodcastDB> { $0.postId == postId }
        let descriptor = FetchDescriptor(predicate: predicate)

        if let existing = (try? ctx.fetch(descriptor))?.first {
            existing.title = podcast.title
            existing.subtitle = podcast.subtitle
            existing.pubDate = podcast.pubDate
            existing.artworkURL = podcast.artworkURL
            existing.link = podcast.link
            existing.podcastURL = podcast.podcastURL
            existing.podcastSize = podcast.podcastSize
            existing.duration = podcast.duration
            existing.podcastFrame = podcast.podcastFrame
            existing.playable = podcast.playable
        } else {
            ctx.insert(podcast)
        }

        try? ctx.save()
        return podcast
    }
}
