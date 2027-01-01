import Foundation
import MacMagazineLibrary
import SwiftData

// MARK: - Feed -

extension Database {
    @MainActor
    func save(feed: [FeedDB]) {
        let ctx = sharedModelContainer.mainContext
        merge(feed, in: ctx)
        try? ctx.save()
        FeedDB.deduplicate(using: ctx)
    }

    @MainActor
    @discardableResult
    func save(feed: FeedDB) -> FeedDB {
        let ctx = sharedModelContainer.mainContext
        merge([feed], in: ctx)
        try? ctx.save()
        return feed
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
        merge(groups.flatMap(\.posts), in: ctx)
        for group in groups {
            reconcile(category: group.category, fetched: group.posts, in: ctx)
        }
        removeDeletedPosts(groups: groups, in: ctx)
        try? ctx.save()
        FeedDB.deduplicate(postIds: groups.flatMap { $0.posts.map(\.postId) }, using: ctx)
    }

    /// Updates the stored posts and inserts the new ones, leaving the save to the caller.
    ///
    /// This runs on the main thread while people scroll, so it looks up all the posts at once and never writes a
    /// value that did not change: each write redraws the cards of that post and sends it to iCloud again.
    @MainActor
    private func merge(_ feed: [FeedDB], in ctx: ModelContext) {
        let postIds = Array(Set(feed.map(\.postId)))
        let descriptor = FetchDescriptor<FeedDB>(predicate: #Predicate { postIds.contains($0.postId) })
        guard !postIds.isEmpty, let existing = try? ctx.fetch(descriptor) else { return }

        var stored = Dictionary(existing.map { ($0.postId, $0) }, uniquingKeysWith: { first, _ in first })
        for post in feed {
            if let existing = stored[post.postId] {
                existing.update(from: post)
            } else {
                ctx.insert(post)
                stored[post.postId] = post
            }
        }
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

        for post in stale {
            post.categories.removeAll { markers.contains($0) }
            post.modifiedAt = Date()
        }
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
        removed.forEach { ctx.delete($0) }
    }
}

// MARK: - Podcast -

extension Database {
    @MainActor
    func save(podcast: [PodcastDB]) {
        let ctx = sharedModelContainer.mainContext
        merge(podcast, in: ctx)
        try? ctx.save()
        PodcastDB.deduplicate(using: ctx)
    }

    @MainActor
    @discardableResult
    func save(podcast: PodcastDB) -> PodcastDB {
        let ctx = sharedModelContainer.mainContext
        merge([podcast], in: ctx)
        try? ctx.save()
        return podcast
    }

    @MainActor
    private func merge(_ podcasts: [PodcastDB], in ctx: ModelContext) {
        let postIds = Array(Set(podcasts.map(\.postId)))
        let descriptor = FetchDescriptor<PodcastDB>(predicate: #Predicate { postIds.contains($0.postId) })
        guard !postIds.isEmpty, let existing = try? ctx.fetch(descriptor) else { return }

        var stored = Dictionary(existing.map { ($0.postId, $0) }, uniquingKeysWith: { first, _ in first })
        for podcast in podcasts {
            if let existing = stored[podcast.postId] {
                existing.update(from: podcast)
            } else {
                ctx.insert(podcast)
                stored[podcast.postId] = podcast
            }
        }
    }
}

// MARK: - Updates -

private extension PersistentModel {
    func set<Value: Equatable>(_ keyPath: ReferenceWritableKeyPath<Self, Value>, to value: Value) {
        guard self[keyPath: keyPath] != value else { return }
        self[keyPath: keyPath] = value
    }
}

private extension FeedDB {
    func update(from post: FeedDB) {
        set(\.title, to: post.title)
        set(\.subtitle, to: post.subtitle)
        set(\.pubDate, to: post.pubDate)
        set(\.author, to: post.author)
        set(\.artworkURL, to: post.artworkURL)
        set(\.link, to: post.link)
        set(\.excerpt, to: post.excerpt)
        set(\.fullContent, to: post.fullContent)

        let current = Set(categories)
        let added = Set(post.categories).subtracting(current)
        if !added.isEmpty {
            categories += added.sorted()
        }
    }
}

private extension PodcastDB {
    func update(from podcast: PodcastDB) {
        set(\.title, to: podcast.title)
        set(\.subtitle, to: podcast.subtitle)
        set(\.pubDate, to: podcast.pubDate)
        set(\.artworkURL, to: podcast.artworkURL)
        set(\.link, to: podcast.link)
        set(\.podcastURL, to: podcast.podcastURL)
        set(\.podcastSize, to: podcast.podcastSize)
        set(\.duration, to: podcast.duration)
        set(\.podcastFrame, to: podcast.podcastFrame)
        set(\.playable, to: podcast.playable)
    }
}
