import FeedLibrary
import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import VideosLibrary

public enum SearchStatus: Equatable {
    case idle
    case searching
    case localResults
    case done
    case error(reason: String)
}

@MainActor @Observable
public final class SearchViewModel {
    public var searchText: String = ""
    public var status: SearchStatus = .idle
    public var shouldFocusSearchField = false
    var results: [SearchResult] = []
    var filter: SearchFilter = .all
    private(set) var filteredSearches: [SearchFilter: FilteredSearch] = [:]
    var recentSearches: [RecentSearchDB] = []
    private(set) var trending: [TrendingPost] = []

    private let queryProcessor: QueryProcessor
    private let localSearch: any LocalSearchServiceProtocol
    private let videoSearch: (any VideoSearchServiceProtocol)?
    private let merger: any SearchResultMergerProtocol
    private let storage: Database
    private var remoteSearch: (any RemoteSearchServiceProtocol)?
    private let trendingService: (any TrendingServiceProtocol)?
    private var trendingLoadedAt: Date?
    private var trendingTask: Task<Void, Never>?
    private static let trendingLifetime: TimeInterval = 30 * 60
    private static let maxRecentSearches = 20
    /// The channel has many videos about the same subject, which would bury everything else.
    private static let maxVideosAmongOthers = 20
    private static let debounceDuration: Duration = .milliseconds(2000)
    private(set) var searchTask: Task<Void, Never>?
    private(set) var filterTasks: [SearchFilter: Task<Void, Never>] = [:]
    private var requestedQuery: String?
    private var intent: QueryIntent?

    public init(storage: Database, videoCatalog: VideoCatalog) {
        self.storage = storage
        self.queryProcessor = QueryProcessor()
        self.localSearch = LocalSearchService()
        self.videoSearch = VideoSearchService(catalog: videoCatalog)
        self.merger = SearchResultMerger()
        self.remoteSearch = RemoteFeedSearchService(storage: storage)
        self.trendingService = TrendingService(storage: storage)
        loadRecentSearches()
    }

    init(
        storage: Database,
        localSearch: some LocalSearchServiceProtocol,
        remoteSearch: (some RemoteSearchServiceProtocol)?,
        merger: some SearchResultMergerProtocol,
        videoSearch: (any VideoSearchServiceProtocol)? = nil,
        trendingService: (any TrendingServiceProtocol)? = nil
    ) {
        self.storage = storage
        self.queryProcessor = QueryProcessor()
        self.localSearch = localSearch
        self.videoSearch = videoSearch
        self.merger = merger
        self.remoteSearch = remoteSearch
        self.trendingService = trendingService
        loadRecentSearches()
    }

    /// - Parameter debounce: Waits for a pause in the typing. A query that was already requested isn't
    ///   repeated: a recent search or the search key starts it at once, and the text change that comes
    ///   along would make it wait.
    public func performSearch(debounce: Bool = true) {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            resetSearch()
            return
        }
        guard !debounce || query != requestedQuery else { return }

        searchTask?.cancel()
        requestedQuery = query

        searchTask = Task {
            if debounce {
                try? await Task.sleep(for: Self.debounceDuration)
                guard !Task.isCancelled else { return }
            }

            status = .searching

            let intent = queryProcessor.process(query)
            clearFilteredSearches()
            self.intent = intent

            let localResults = localSearch.search(
                intent: intent,
                context: storage.sharedModelContainer.mainContext
            )

            guard !Task.isCancelled else { return }
            results = localResults
            if !localResults.isEmpty {
                status = .localResults
            }
            searchFiltered()

            async let videos: Void = searchVideos(intent: intent)
            await searchRemote(intent: intent)
            await videos

            guard !Task.isCancelled else { return }
            if case .error = status { return }
            status = .done

            saveRecentSearch(query)
        }
    }

    public func clearSearch() {
        searchText = ""
        resetSearch()
    }

    public func selectRecentSearch(_ search: RecentSearchDB) {
        searchText = search.query
        performSearch(debounce: false)
    }

    public func clearRecentSearches() {
        let context = storage.sharedModelContainer.mainContext
        for search in recentSearches {
            context.delete(search)
        }
        try? context.save()
        recentSearches = []
    }

    public func removeRecentSearch(_ search: RecentSearchDB) {
        let context = storage.sharedModelContainer.mainContext
        context.delete(search)
        try? context.save()
        recentSearches.removeAll { $0.query == search.query }
    }
}

// MARK: - Trending

extension SearchViewModel {
    /// Loads the most viewed posts of the week, at most once every 30 minutes (how often the
    /// website updates them). Failures are silent: the section keeps its last posts or stays hidden.
    public func loadTrending(now: Date = Date()) async {
        if let trendingTask { return await trendingTask.value }
        guard let trendingService else { return }
        if let trendingLoadedAt, now.timeIntervalSince(trendingLoadedAt) < Self.trendingLifetime { return }

        // Not tied to the caller, so leaving the tab halfway doesn't throw the download away.
        let task = Task {
            guard let posts = try? await trendingService.trending(), !posts.isEmpty else { return }
            trending = posts
            trendingLoadedAt = now
            ImagePreloader.preload(posts.compactMap { URL(string: $0.artworkURL) })
        }
        trendingTask = task
        await task.value
        trendingTask = nil
    }
}

// MARK: - Filters

struct FilteredSearch {
    var results: [SearchResult]
    var status: SearchStatus
}

extension SearchViewModel {
    var visibleResults: [SearchResult] {
        filteredSearches[filter]?.results ?? results.matching(filter)
    }

    var visibleStatus: SearchStatus {
        filteredSearches[filter]?.status ?? status
    }

    /// Searches again for the chosen type only. The website returns few results at a time, so hiding
    /// the other types could leave nothing to show even when there is more to be found.
    func searchFiltered() {
        let filter = filter
        guard filter != .all, let intent else { return }
        switch filteredSearches[filter]?.status {
        case .searching, .done: return
        default: break
        }

        var localIntent = intent
        localIntent.contentTypes = []
        let found = merger.merge(
            existing: results,
            incoming: localSearch.search(intent: localIntent, context: storage.sharedModelContainer.mainContext),
            intent: intent
        )
        filteredSearches[filter] = FilteredSearch(results: found.matching(filter), status: .searching)

        filterTasks[filter] = Task { [localIntent] in
            do {
                var results = found
                if filter == .videos, let videoSearch {
                    let videos = await videoSearch.search(intent: localIntent, limit: nil)
                    results = merger.merge(existing: found, incoming: videos, intent: intent)
                }
                if let scope = filter.remoteScope, !intent.remoteSearchTerm.isEmpty, let remoteSearch {
                    let incoming = try await remoteSearch.search(term: intent.remoteSearchTerm, scope: scope, page: 0)
                    results = merger.merge(existing: found, incoming: incoming, intent: intent)
                }
                guard !Task.isCancelled else { return }
                filteredSearches[filter] = FilteredSearch(results: results.matching(filter), status: .done)
            } catch {
                guard !Task.isCancelled else { return }
                filteredSearches[filter]?.status = .error(reason: error.localizedDescription)
            }
        }
    }
}

private extension SearchViewModel {
    func resetSearch() {
        searchTask?.cancel()
        clearFilteredSearches()
        requestedQuery = nil
        intent = nil
        filter = .all
        results = []
        status = .idle
    }

    func clearFilteredSearches() {
        filterTasks.values.forEach { $0.cancel() }
        filterTasks = [:]
        filteredSearches = [:]
    }
}

// MARK: - Video and Remote Search

private extension SearchViewModel {

    func searchVideos(intent: QueryIntent) async {
        guard let videos = await videoSearch?.search(intent: intent, limit: Self.maxVideosAmongOthers),
              !videos.isEmpty, !Task.isCancelled else { return }
        results = merger.merge(existing: results, incoming: videos, intent: intent)
        if status == .searching {
            status = .localResults
        }
    }

    func searchRemote(intent: QueryIntent) async {
        guard !intent.remoteSearchTerm.isEmpty else { return }

        do {
            if let feedResults = try await remoteSearch?.search(
                term: intent.remoteSearchTerm,
                scope: .everything,
                page: 0
            ) {
                guard !Task.isCancelled else { return }
                results = merger.merge(existing: results, incoming: feedResults, intent: intent)
            }
        } catch {
            status = .error(reason: error.localizedDescription)
        }
    }
}

// MARK: - Opened Results

extension SearchViewModel {
    /// Results that came from the website aren't stored, so their favorite and read marks would be
    /// lost. Stores the opened one and points its result to the stored post.
    func storeOpenedResult(_ feed: FeedDB) {
        let post = feed.stored(in: storage.sharedModelContainer.mainContext)
        guard post !== feed else { return }

        func pointingToStoredPost(_ result: SearchResult) -> SearchResult {
            guard result.type == .news, result.id == feed.postId else { return result }
            var stored = post.toSearchResult(relevanceScore: result.relevanceScore)
            stored.websiteRank = result.websiteRank
            return stored
        }
        results = results.map(pointingToStoredPost)
        for filter in filteredSearches.keys {
            filteredSearches[filter]?.results = filteredSearches[filter]?.results.map(pointingToStoredPost) ?? []
        }
    }
}

// MARK: - Recent Searches

private extension SearchViewModel {

    func loadRecentSearches() {
        let descriptor = FetchDescriptor<RecentSearchDB>(
            sortBy: [SortDescriptor(\RecentSearchDB.timestamp, order: .reverse)]
        )
        let context = storage.sharedModelContainer.mainContext
        recentSearches = (try? context.fetch(descriptor)) ?? []
    }

    func saveRecentSearch(_ query: String) {
        let context = storage.sharedModelContainer.mainContext
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        if let existing = recentSearches.first(where: { $0.query == trimmed }) {
            context.delete(existing)
        }

        context.insert(RecentSearchDB(query: trimmed))
        try? context.save()

        loadRecentSearches()
        if recentSearches.count > Self.maxRecentSearches {
            for item in recentSearches.dropFirst(Self.maxRecentSearches) {
                context.delete(item)
            }
            try? context.save()
            loadRecentSearches()
        }
    }
}
