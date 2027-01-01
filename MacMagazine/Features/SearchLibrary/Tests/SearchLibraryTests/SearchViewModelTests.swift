import FeedLibrary
import Foundation
import MacMagazineLibrary
@testable import SearchLibrary
import SwiftData
import Testing

@MainActor
private struct MockLocalSearchService: LocalSearchServiceProtocol {
    var resultsToReturn: [SearchResult] = []

    func search(intent: QueryIntent, context: ModelContext) -> [SearchResult] {
        resultsToReturn
    }
}

@MainActor
private final class MockRemoteSearchService: RemoteSearchServiceProtocol {
    var resultsToReturn: [SearchResult]
    var resultsByScope: [FeedSearchScope: [SearchResult]] = [:]
    var errorToThrow: Error?
    private(set) var scopes: [FeedSearchScope] = []

    init(resultsToReturn: [SearchResult] = [], errorToThrow: Error? = nil) {
        self.resultsToReturn = resultsToReturn
        self.errorToThrow = errorToThrow
    }

    func search(term: String, scope: FeedSearchScope, page: Int) async throws -> [SearchResult] {
        scopes.append(scope)
        if let error = errorToThrow { throw error }
        return resultsByScope[scope] ?? resultsToReturn
    }
}

private struct MockMerger: SearchResultMergerProtocol {
    func merge(existing: [SearchResult], incoming: [SearchResult], intent: QueryIntent) -> [SearchResult] {
        existing + incoming
    }
}

@MainActor
private final class MockTrendingService: TrendingServiceProtocol {
    var posts: [TrendingPost]
    var error: Error?
    private(set) var calls = 0

    init(posts: [TrendingPost] = []) {
        self.posts = posts
    }

    func trending() async throws -> [TrendingPost] {
        calls += 1
        if let error { throw error }
        return posts
    }
}

private func makeResult(
    id: String = "test_1",
    type: SearchResultType = .news,
    title: String = "Test Result",
    pubDate: Date = Date()
) -> SearchResult {
    SearchResult(
        id: id,
        type: type,
        pubDate: pubDate,
        relevanceScore: 0,
        feedDB: nil,
        podcastDB: nil,
        video: nil
    )
}

private final class MockVideoSearchService: VideoSearchServiceProtocol {
    let results: [SearchResult]
    private(set) var limits: [Int?] = []

    init(results: [SearchResult]) {
        self.results = results
    }

    func search(intent: QueryIntent, limit: Int?) async -> [SearchResult] {
        limits.append(limit)
        return Array(results.prefix(limit ?? results.count))
    }
}

@Suite("SearchViewModel Tests")
@MainActor
struct SearchViewModelTests {

    private func makeViewModel(
        localResults: [SearchResult] = [],
        remoteResults: [SearchResult] = [],
        remoteError: Error? = nil,
        trendingService: MockTrendingService? = nil
    ) -> SearchViewModel {
        let storage = Database(
            models: [RecentSearchDB.self],
            inMemory: true
        )
        let localSearch = MockLocalSearchService(resultsToReturn: localResults)
        let remoteSearch = MockRemoteSearchService(
            resultsToReturn: remoteResults,
            errorToThrow: remoteError
        )
        return SearchViewModel(
            storage: storage,
            localSearch: localSearch,
            remoteSearch: remoteSearch,
            merger: MockMerger(),
            trendingService: trendingService
        )
    }

    private func waitForSearch(_ viewModel: SearchViewModel) async {
        await viewModel.searchTask?.value
        for task in viewModel.filterTasks.values {
            await task.value
        }
    }

    // MARK: - Search State

    @Test("Initial state is idle with empty results")
    func initialState() {
        let viewModel = makeViewModel()
        #expect(viewModel.status == .idle)
        #expect(viewModel.results.isEmpty)
        #expect(viewModel.searchText.isEmpty)
    }

    @Test("Empty search text resets to idle")
    func emptySearchResetsToIdle() {
        let viewModel = makeViewModel()
        viewModel.searchText = "   "
        viewModel.performSearch()
        #expect(viewModel.status == .idle)
        #expect(viewModel.results.isEmpty)
    }

    @Test("clearSearch resets all state")
    func clearSearchResetsState() {
        let viewModel = makeViewModel()
        viewModel.searchText = "iPhone"
        viewModel.clearSearch()
        #expect(viewModel.searchText.isEmpty)
        #expect(viewModel.results.isEmpty)
        #expect(viewModel.status == .idle)
    }

    @Test("Search with local results shows localResults then done")
    func searchShowsLocalThenDone() async {
        let localResults = [makeResult(title: "iPhone 17")]
        let viewModel = makeViewModel(localResults: localResults)

        viewModel.searchText = "iPhone"
        viewModel.performSearch(debounce: false)

        await waitForSearch(viewModel)

        #expect(viewModel.status == .done)
        #expect(!viewModel.results.isEmpty)
    }

    @Test("Search with remote error sets error status")
    func searchWithRemoteError() async {
        let viewModel = makeViewModel(
            remoteError: URLError(.notConnectedToInternet)
        )

        viewModel.searchText = "iPhone"
        viewModel.performSearch(debounce: false)

        await waitForSearch(viewModel)

        if case .error = viewModel.status {
            // expected
        } else {
            Issue.record("Expected .error status, got \(viewModel.status)")
        }
    }

    @Test("Search merges local and remote results")
    func searchMergesResults() async {
        let local = [makeResult(id: "local_1", title: "Local Result")]
        let remote = [makeResult(id: "remote_1", title: "Remote Result")]
        let viewModel = makeViewModel(localResults: local, remoteResults: remote)

        viewModel.searchText = "test"
        viewModel.performSearch(debounce: false)

        await waitForSearch(viewModel)

        #expect(viewModel.results.count == 2)
        #expect(viewModel.status == .done)
    }

    // MARK: - Recent Searches

    @Test("Recent searches initially empty")
    func recentSearchesEmpty() {
        let viewModel = makeViewModel()
        #expect(viewModel.recentSearches.isEmpty)
    }

    @Test("Search saves to recent searches after completion")
    func searchSavesToRecent() async {
        let viewModel = makeViewModel()
        viewModel.searchText = "iPhone test"
        viewModel.performSearch(debounce: false)

        await waitForSearch(viewModel)

        #expect(!viewModel.recentSearches.isEmpty)
        #expect(viewModel.recentSearches.first?.query == "iPhone test")
    }

    @Test("clearRecentSearches removes all history")
    func clearRecentSearches() async {
        let viewModel = makeViewModel()

        viewModel.searchText = "test query"
        viewModel.performSearch(debounce: false)
        await waitForSearch(viewModel)
        #expect(!viewModel.recentSearches.isEmpty)

        viewModel.clearRecentSearches()
        #expect(viewModel.recentSearches.isEmpty)
    }

    @Test("removeRecentSearch removes specific entry")
    func removeSpecificRecentSearch() async {
        let viewModel = makeViewModel()

        viewModel.searchText = "first query"
        viewModel.performSearch(debounce: false)
        await waitForSearch(viewModel)

        viewModel.searchText = "second query"
        viewModel.performSearch(debounce: false)
        await waitForSearch(viewModel)

        let countBefore = viewModel.recentSearches.count
        #expect(countBefore >= 2)

        if let toRemove = viewModel.recentSearches.first(where: { $0.query == "first query" }) {
            viewModel.removeRecentSearch(toRemove)
        }

        #expect(viewModel.recentSearches.count == countBefore - 1)
        #expect(!viewModel.recentSearches.contains { $0.query == "first query" })
    }

    // MARK: - Recent search tapped

    @Test("A recent search isn't delayed by the text change that comes with it")
    func recentSearchStartsAtOnce() async {
        let viewModel = makeViewModel(remoteResults: [makeResult()])

        viewModel.selectRecentSearch(RecentSearchDB(query: "ipad"))
        let startedSearch = viewModel.searchTask
        viewModel.performSearch()
        #expect(viewModel.searchTask == startedSearch)
        await waitForSearch(viewModel)

        #expect(viewModel.status == .done)
        #expect(viewModel.results.count == 1)
    }

    // MARK: - Filters

    private func makeFilterableSearch(
        local: [SearchResult] = [],
        videos: MockVideoSearchService? = nil
    ) async -> (viewModel: SearchViewModel, remote: MockRemoteSearchService) {
        let remote = MockRemoteSearchService()
        remote.resultsByScope = [
            .everything: [makeResult(id: "podcast", type: .podcast)],
            .posts: [makeResult(id: "post")],
            .podcasts: [makeResult(id: "podcast", type: .podcast), makeResult(id: "old podcast", type: .podcast)]
        ]
        let viewModel = SearchViewModel(
            storage: Database(models: [RecentSearchDB.self], inMemory: true),
            localSearch: MockLocalSearchService(resultsToReturn: local),
            remoteSearch: remote,
            merger: SearchResultMerger(),
            videoSearch: videos
        )
        viewModel.searchText = "ipad"
        viewModel.performSearch(debounce: false)
        await waitForSearch(viewModel)
        return (viewModel, remote)
    }

    @Test("A filter asks the website for its type and shows nothing else")
    func filterSearchesItsType() async {
        let (viewModel, remote) = await makeFilterableSearch()
        #expect(viewModel.visibleResults.map(\.id) == ["podcast"])

        viewModel.filter = .posts
        viewModel.searchFiltered()
        #expect(viewModel.visibleResults.isEmpty)
        #expect(viewModel.visibleStatus == .searching)
        await waitForSearch(viewModel)
        #expect(viewModel.visibleResults.map(\.id) == ["post"])
        #expect(viewModel.visibleStatus == .done)

        viewModel.filter = .podcast
        viewModel.searchFiltered()
        await waitForSearch(viewModel)
        #expect(Set(viewModel.visibleResults.map(\.id)) == ["podcast", "old podcast"])
        #expect(remote.scopes == [.everything, .posts, .podcasts])
    }

    @Test("Going back to a filter doesn't search again, and everything stays as it was")
    func filterIsKept() async {
        let (viewModel, remote) = await makeFilterableSearch()
        for filter in [SearchFilter.posts, .all, .posts] {
            viewModel.filter = filter
            viewModel.searchFiltered()
            await waitForSearch(viewModel)
        }
        #expect(remote.scopes == [.everything, .posts])

        viewModel.filter = .all
        #expect(viewModel.visibleResults.map(\.id) == ["podcast"])
    }

    @Test("Everything shows some videos, and the filter shows all of them without asking the website")
    func videosFilter() async {
        let videos = MockVideoSearchService(results: (0..<30).map { makeResult(id: "video \($0)", type: .video) })
        let (viewModel, remote) = await makeFilterableSearch(local: [makeResult(id: "stored post")], videos: videos)
        #expect(viewModel.visibleResults.count { $0.type == .video } == 20)
        #expect(viewModel.visibleResults.count == 22)

        viewModel.filter = .videos
        viewModel.searchFiltered()
        await waitForSearch(viewModel)

        #expect(viewModel.visibleResults.count == 30)
        #expect(viewModel.visibleResults.allSatisfy { $0.type == .video })
        #expect(viewModel.visibleStatus == .done)
        #expect(videos.limits == [20, nil])
        #expect(remote.scopes == [.everything])
    }

    @Test("A filter that failed is tried again when chosen again")
    func filterFailure() async {
        let (viewModel, remote) = await makeFilterableSearch()

        remote.errorToThrow = URLError(.notConnectedToInternet)
        viewModel.filter = .posts
        viewModel.searchFiltered()
        await waitForSearch(viewModel)
        guard case .error = viewModel.visibleStatus else {
            Issue.record("Expected .error, got \(viewModel.visibleStatus)")
            return
        }
        #expect(viewModel.status == .done)

        remote.errorToThrow = nil
        viewModel.searchFiltered()
        await waitForSearch(viewModel)
        #expect(viewModel.visibleResults.map(\.id) == ["post"])
    }

    @Test("A new query keeps the filter, and erasing the text goes back to everything")
    func filterAcrossSearches() async {
        let (viewModel, remote) = await makeFilterableSearch()
        viewModel.filter = .posts
        viewModel.searchFiltered()
        await waitForSearch(viewModel)

        viewModel.searchText = "ipad mini"
        viewModel.performSearch(debounce: false)
        await waitForSearch(viewModel)
        #expect(viewModel.filter == .posts)
        #expect(viewModel.visibleResults.map(\.id) == ["post"])
        #expect(remote.scopes.count { $0 == .posts } == 2)

        viewModel.searchText = ""
        viewModel.performSearch()
        #expect(viewModel.filter == .all)
        #expect(viewModel.visibleResults.isEmpty)
    }

    // MARK: - Trending

    @Test("Trending is refreshed only after 30 minutes")
    func trendingRefreshInterval() async {
        let now = Date(timeIntervalSince1970: 1_798_200_000)
        let service = MockTrendingService(posts: [TrendingPost(postId: "1", title: "First", pubDate: now)])
        let viewModel = makeViewModel(trendingService: service)

        await viewModel.loadTrending(now: now)
        await viewModel.loadTrending(now: now.addingTimeInterval(29 * 60))
        #expect(viewModel.trending.map(\.postId) == ["1"])
        #expect(service.calls == 1)

        service.posts = [TrendingPost(postId: "2", title: "Second", pubDate: now)]
        await viewModel.loadTrending(now: now.addingTimeInterval(31 * 60))
        #expect(viewModel.trending.map(\.postId) == ["2"])
    }

    @Test("A trending failure keeps the last posts and is retried on the next visit")
    func trendingFailure() async {
        let now = Date(timeIntervalSince1970: 1_798_200_000)
        let service = MockTrendingService(posts: [TrendingPost(postId: "1", title: "First", pubDate: now)])
        let viewModel = makeViewModel(trendingService: service)
        await viewModel.loadTrending(now: now)

        service.error = URLError(.notConnectedToInternet)
        await viewModel.loadTrending(now: now.addingTimeInterval(31 * 60))
        await viewModel.loadTrending(now: now.addingTimeInterval(32 * 60))

        #expect(viewModel.trending.map(\.postId) == ["1"])
        #expect(viewModel.status == .idle)
        #expect(service.calls == 3)
    }

    // MARK: - Debounce & Cancellation

    @Test("Rapid searches cancel previous tasks")
    func rapidSearchesCancelPrevious() async {
        let viewModel = makeViewModel()

        viewModel.searchText = "first"
        viewModel.performSearch(debounce: false)
        let firstSearch = viewModel.searchTask

        viewModel.searchText = "second"
        viewModel.performSearch(debounce: false)

        await firstSearch?.value
        await waitForSearch(viewModel)

        #expect(viewModel.recentSearches.contains { $0.query == "second" })
        #expect(!viewModel.recentSearches.contains { $0.query == "first" })
    }

    @Test("Search transitions to terminal status")
    func searchTransitionsToTerminalStatus() async {
        let viewModel = makeViewModel()
        viewModel.searchText = "test"
        viewModel.performSearch(debounce: false)

        await waitForSearch(viewModel)

        switch viewModel.status {
        case .done, .error:
            break
        default:
            Issue.record("Expected .done or .error, got \(viewModel.status)")
        }
    }
}
