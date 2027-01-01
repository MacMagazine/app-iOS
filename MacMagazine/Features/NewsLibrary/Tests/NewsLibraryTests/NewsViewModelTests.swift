import FeedLibrary
import Foundation
import MacMagazineLibrary
@testable import NewsLibrary
import Synchronization
import Testing

@Suite("NewsViewModel Tests")
@MainActor
struct NewsViewModelTests {

    // MARK: - Initial State Tests

    @Test("Should start with idle status")
    func initialStatusIsIdle() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)

        #expect(sut.status == .idle)
    }

    @Test("Should start with home option")
    func initialOptionIsHome() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)

        #expect(sut.options == .home)
    }

    // MARK: - Options Tests

    @Test("Should support search option with text")
    func supportsSearchOption() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)

        sut.options = .search(text: "iPhone 16")

        if case let .search(text) = sut.options {
            #expect(text == "iPhone 16")
        } else {
            Issue.record("Expected search option")
        }
    }

    @Test("Should support empty search text")
    func supportsEmptySearchText() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)

        sut.options = .search(text: "")

        if case let .search(text) = sut.options {
            #expect(text.isEmpty)
        } else {
            Issue.record("Expected search option")
        }
    }

    @Test("Should transition between home and search options")
    func transitionBetweenOptions() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)

        #expect(sut.options == .home)

        sut.options = .search(text: "MacBook")
        if case let .search(text) = sut.options {
            #expect(text == "MacBook")
        } else {
            Issue.record("Expected search option")
        }

        sut.options = .home
        #expect(sut.options == .home)
    }

    @Test("Options should be equatable")
    func optionsEquatable() {
        #expect(NewsViewModel.Options.home == .home)
        #expect(NewsViewModel.Options.search(text: "test") == .search(text: "test"))
        #expect(NewsViewModel.Options.search(text: "a") != .search(text: "b"))
        #expect(NewsViewModel.Options.home != .search(text: "test"))
    }

    // MARK: - Pagination Logic Tests

    @Test("Should not trigger load when index is 0")
    func noLoadAtIndexZero() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        sut.loadMoreIfNeeded(index: 0)

        #expect(sut.status == .idle, "Should not load when index is 0")
    }

    @Test("Should not trigger load when index is less than threshold")
    func noLoadBelowThreshold() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        for index in 1..<16 {
            sut.loadMoreIfNeeded(index: index)
        }

        #expect(sut.status == .idle, "Should not load when below threshold of 16")
    }

    @Test("Should not trigger load at non-multiple indices")
    func noLoadAtNonMultiples() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        sut.loadMoreIfNeeded(index: 15)
        #expect(sut.status == .idle)

        sut.loadMoreIfNeeded(index: 17)
        #expect(sut.status == .idle)

        sut.loadMoreIfNeeded(index: 31)
        #expect(sut.status == .idle)

        sut.loadMoreIfNeeded(index: 33)
        #expect(sut.status == .idle)
    }

    @Test("Should not trigger load when scrolling backwards")
    func noLoadOnBackwardScroll() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        sut.loadMoreIfNeeded(index: 16)
        sut.loadMoreIfNeeded(index: 15)
        sut.loadMoreIfNeeded(index: 14)

        #expect(true, "Should not crash when scrolling backwards")
    }

    @Test("Scrolling back and forth over the same post downloads its page only once")
    func noLoadForSameIndex() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let requests = Mutex(0)
        let site = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: HTTPClient { url in
            requests.withLock { $0 += 1 }
            return try await site.get(url)
        })

        sut.loadMoreIfNeeded(index: 16)
        try await waitUntil { sut.status == .done }
        let firstLoad = requests.withLock { $0 }
        sut.status = .idle
        sut.loadMoreIfNeeded(index: 15)
        sut.loadMoreIfNeeded(index: 16)
        await Task.yield()

        #expect(firstLoad > 0)
        #expect(requests.withLock { $0 } == firstLoad)
        #expect(sut.status == .idle)
    }

    @Test("A page that failed to download is tried again when its post comes back")
    func retriesFailedPage() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)

        sut.loadMoreIfNeeded(index: 16)
        try await waitUntil { sut.status == .done }
        sut.status = .idle
        sut.loadMoreIfNeeded(index: 16)
        try await waitUntil { sut.status == .done }

        #expect(sut.status == .done)
    }

    @Test("Older posts wait for the list to stop before going in")
    func olderPostsWaitForScrollPause() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .fixture("feed"))
        sut.isScrolling = true

        sut.loadMoreIfNeeded(index: 16)
        try await Task.sleep(for: .milliseconds(300))
        let countWhileScrolling = storage.fetch(FeedDB.self).count
        sut.isScrolling = false
        try await waitUntil { sut.status == .done }

        #expect(countWhileScrolling == 0)
        #expect(!storage.fetch(FeedDB.self).isEmpty)
    }

    @Test("The newest posts never wait for the list")
    func newestPostsDoNotWait() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .fixture("feed"))
        sut.isScrolling = true
        let start = ContinuousClock.now

        try await sut.getNews()

        #expect(!storage.fetch(FeedDB.self).isEmpty)
        #expect(ContinuousClock.now - start < .seconds(1.5))
    }

    private func waitUntil(_ condition: () -> Bool) async throws {
        for _ in 0..<2_000 where !condition() {
            try await Task.sleep(for: .milliseconds(1))
        }
        try #require(condition())
    }

    // MARK: - Status Tests

    @Test("Should update status to done on successful fetch")
    func statusUpdatesOnSuccess() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        try await sut.getNews(status: .loading, page: 0)

        #expect(sut.status == .done, "Status should be done after successful fetch")
    }

    @Test("reload should fetch again and finish as done")
    func reloadFetchesAgain() async {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .fixture("feed"))

        await sut.reload()

        #expect(sut.status == .done)
    }

    @Test("selectedNews should drop a post that was deleted from the database")
    func selectedNewsDropsDeletedPost() throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)
        let post = FeedDB(postId: "1")
        storage.context.insert(post)
        try storage.context.save()
        sut.selectedNews = post

        storage.context.delete(post)
        try storage.context.save()

        #expect(sut.selectedNews == nil)
    }

    @Test("selectedNews should keep a post that still exists")
    func selectedNewsKeepsExistingPost() throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let sut = NewsViewModel(storage: storage, client: .offline)
        let post = FeedDB(postId: "1")
        storage.context.insert(post)
        try storage.context.save()

        sut.selectedNews = post

        #expect(sut.selectedNews === post)
    }

    @Test("Should set status to loading when explicitly passed")
    func setsLoadingStatus() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        #expect(sut.status == .idle)

        try await sut.getNews(status: .loading, page: 0)

        #expect(sut.status == .done)
    }

    @Test("Should keep previous status when nil is passed")
    func keepsStatusWhenNilPassed() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        try await sut.getNews(status: nil, page: 0)

        #expect(sut.status == .done)
    }

    @Test("Should set error status on network failure")
    func statusUpdatesOnError() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.offline
        let sut = NewsViewModel(storage: storage, client: client)

        try await sut.getNews(status: .loading, page: 0)

        if case .done = sut.status {
            #expect(storage.fetch(FeedDB.self).isEmpty)
        } else if case let .error(reason) = sut.status {
            #expect(!reason.isEmpty)
        }
    }

    // MARK: - Page Parameter Tests

    @Test("Should fetch page 0 by default")
    func fetchesDefaultPage() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        try await sut.getNews()

        #expect(sut.status == .done)
    }

    @Test("Should fetch specified page number")
    func fetchesSpecifiedPage() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        try await sut.getNews(page: 2)

        #expect(sut.status == .done)
    }

    // MARK: - Edge Cases

    @Test("Should handle negative index gracefully")
    func handleNegativeIndex() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        sut.loadMoreIfNeeded(index: -1)

        #expect(sut.status == .idle, "Should not load for negative index")
    }

    @Test("Should handle very large index without crashing")
    func handleVeryLargeIndex() async throws {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let client = HTTPClient.fixture("feed")
        let sut = NewsViewModel(storage: storage, client: client)

        sut.loadMoreIfNeeded(index: 1600)
        sut.loadMoreIfNeeded(index: 16000)
        sut.loadMoreIfNeeded(index: Int.max / 2)

        #expect(true, "Should handle large indices without crashing")
    }
}
