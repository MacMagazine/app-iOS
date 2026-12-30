import Foundation
import MacMagazineLibrary
import NetworkLibrary
import StorageLibrary
import SwiftData

@MainActor @Observable
public class FeedViewModel {
    public var status: Status = .idle

    public enum Status: Equatable {
        case idle
        case loading
        case done
        case error(reason: String)

        var reason: String? {
            switch self {
            case let .error(reason):
                return reason
            default:
                return nil
            }
        }
    }

    let storage: Database
    let networkService: NetworkService

    public var context: ModelContext { storage.context }

    public init(
        network: Network? = nil,
        storage: Database
    ) {
        self.storage = storage
        self.networkService = NetworkService(network: network)
    }

    public func getFeed(page: Int = 0) async throws {
        guard status != .loading else { return }
        status = .loading
        do {
            try await Task {
                async let highlights = self.fetch(category: .highlights, page: page)
                async let appletv = self.fetch(category: .appletv, page: page)
                async let reviews = self.fetch(category: .reviews, page: page)
                async let tutoriais = self.fetch(category: .tutorials, page: page)
                async let rumors = self.fetch(category: .rumors, page: page)
                async let offers = self.fetch(category: .offers, page: page)
                async let news = self.fetch(category: .news, page: page)

                let groups: [(category: NewsCategory, posts: [FeedDB])] = [
                    (.highlights, try await highlights.toFeedDB),
                    (.appletv, try await appletv.toFeedDB),
                    (.reviews, try await reviews.toFeedDB),
                    (.tutorials, try await tutoriais.toFeedDB),
                    (.rumors, try await rumors.toFeedDB),
                    (.offers, try await offers.toFeedDB),
                    (.news, try await news.toFeedDB)
                ]
                self.storage.save(feed: groups)
            }.value
            status = .done
        } catch {
            status = .error(reason: (error as? NetworkAPIError)?.description ?? error.localizedDescription)
        }
    }

    public func getWidgetData(limit: Int = 3) async throws -> [WidgetData] {
        do {
            let data = try await fetch(category: .all, page: 0)
            return Array(data.prefix(limit)).toWidgetData
        } catch {
            status = .error(reason: (error as? NetworkAPIError)?.description ?? error.localizedDescription)
            return []
        }
    }

    public func getPodcast(page: Int = 1) async throws {
        guard status != .loading else { return }
        do {
            status = .loading
            let podcasts = try await fetch(category: .podcast, page: page)
            storage.save(podcast: podcasts.toPodcastDB)
            status = .done
        } catch {
            status = .error(reason: (error as? NetworkAPIError)?.description ?? error.localizedDescription)
        }
    }

}

// MARK: - Watch

extension FeedViewModel {
    /// Downloads the latest posts and drops the older ones, so the list never has a gap in it.
    ///
    /// - Parameter openPostId: The post being read, kept even when it's no longer in the list.
    @discardableResult
    public func getWatchFeed(keeping openPostId: String? = nil) async throws -> [FeedDB] {
        do {
            status = .loading
            let feed = try await fetch(category: .all, page: 0, parseFullContent: true).toFeedDB
            storage.save(feed: feed)
            storage.removePosts(notIn: feed, keeping: openPostId)
            status = .done
            return feed
        } catch {
            status = .error(reason: (error as? NetworkAPIError)?.description ?? error.localizedDescription)
            return []
        }
    }

    /// Downloads the posts that come before the ones already listed. The first page is `getWatchFeed`.
    public func getWatchFeed(page: Int) async throws -> [FeedDB] {
        let feed = try await fetch(category: .all, page: page, parseFullContent: true).toFeedDB
        storage.save(feed: feed)
        return feed
    }
}

// MARK: - Single post

extension FeedViewModel {
    private static let maximumPagesPerDay = 3

    /// Downloads a post by its address and saves it, returning `nil` when the site doesn't list it.
    public func storePost(at permalink: PostPermalink) async throws -> FeedDB? {
        for page in 1...Self.maximumPagesPerDay {
            let data = try await networkService.fetch(publishedWith: permalink, page: page)
            let posts: [XMLPost] = try await withCheckedThrowingContinuation { continuation in
                Self.parse(
                    data,
                    category: NewsCategory.news.filterKey,
                    numberOfPosts: -1,
                    parseFullContent: false,
                    continuation: continuation
                )
            }
            guard !posts.isEmpty else { return nil }

            if let post = posts.first(where: { permalink.matches($0.link) }) {
                storage.save(feed: [post].toFeedDB)
                return FeedDB.post(at: permalink, using: storage.sharedModelContainer.mainContext)
            }
        }
        return nil
    }
}

// MARK: - Search (returns transient results without saving to SwiftData)

extension FeedViewModel {
    public func search(
        term: String,
        scope: FeedSearchScope = .everything,
        page: Int = 0
    ) async throws -> (feed: [FeedDB], podcasts: [PodcastDB]) {
        let data = try await networkService.search(term: term, scope: scope, page: page)
        let posts: [XMLPost] = try await withCheckedThrowingContinuation { continuation in
            Self.parse(
                data,
                category: "",
                numberOfPosts: -1,
                parseFullContent: false,
                continuation: continuation
            )
        }
        let podcastPosts = posts.filter { !$0.podcastURL.isEmpty }
        let feedPosts = posts.filter { $0.podcastURL.isEmpty }
        return (feed: feedPosts.toFeedDB, podcasts: podcastPosts.toPodcastDB)
    }
}

// MARK: - Trending (returns transient results without saving to SwiftData)

extension FeedViewModel {
    private static let trendingPeriod: TimeInterval = 7 * 24 * 60 * 60
    private static let trendingPages = [0, 2, 3]

    /// Most viewed posts among those published in the last 7 days, best first.
    ///
    /// The feed ranks posts of any age, so older ones are skipped and further pages are
    /// only fetched while there are fewer than `limit` recent posts.
    public func trending(limit: Int = 5, now: Date = Date()) async throws -> [TrendingPost] {
        let oldestDate = now.addingTimeInterval(-Self.trendingPeriod)
        var trending: [TrendingPost] = []

        for page in Self.trendingPages where trending.count < limit {
            let data = try await networkService.fetchMostViewed(page: page)
            let posts: [XMLPost] = try await withCheckedThrowingContinuation { continuation in
                Self.parse(
                    data,
                    category: NewsCategory.news.filterKey,
                    numberOfPosts: -1,
                    parseFullContent: false,
                    continuation: continuation
                )
            }
            for post in posts.toTrendingPosts
            where post.pubDate >= oldestDate && !trending.contains(where: { $0.id == post.id }) {
                trending.append(post)
            }
        }

        return Array(trending.prefix(limit))
    }
}

extension FeedViewModel {
    private func fetch(
        category: NewsCategory,
        page: Int,
        parseFullContent: Bool = false
    ) async throws -> [XMLPost] {
        do {
            let data = try await networkService.fetch(category: category, page: page)
            return try await withCheckedThrowingContinuation { continuation in
                Self.parse(
                    data,
                    category: category.filterKey,
                    numberOfPosts: -1,
                    parseFullContent: parseFullContent,
                    continuation: continuation)
            }

        } catch {
            throw error
        }
    }
}

extension FeedViewModel {
    private static func parse(
        _ data: Data,
        category: String,
        numberOfPosts: Int,
        parseFullContent: Bool,
        continuation: CheckedContinuation<[XMLPost], Error>?
    ) {
        let parser = XMLParser(data: data)
        let apiParser = APIXMLParser(numberOfPosts: numberOfPosts,
                                     category: category,
                                     parseFullContent: parseFullContent,
                                     continuation: continuation)
        parser.delegate = apiParser
        parser.parse()
    }
}
