@testable import MacMagazineUILibrary
import Testing
import WebKit

@Suite("Web page cache Tests")
@MainActor
struct WebPageCacheTests {
    private let cache = WebPageCache.shared

    private func makePage(for key: String) -> WebPage {
        cache.page(for: key, configurationProvider: { WebPage.Configuration() })
    }

    @Test("A page whose first load was interrupted should still have to load")
    func interruptedLoad() {
        let key = "interrupted"
        defer { cache.removePage(for: key) }

        let page = makePage(for: key)

        #expect(!cache.isLoaded(for: key))
        #expect(makePage(for: key) === page)
    }

    @Test("A page that finished loading should not load again")
    func finishedLoad() {
        let key = "finished"
        defer { cache.removePage(for: key) }

        _ = makePage(for: key)
        cache.markAsLoaded(for: key)

        #expect(cache.isLoaded(for: key))
    }

    @Test("A page removed from the cache should load again")
    func removedPage() {
        let key = "removed"
        _ = makePage(for: key)
        cache.markAsLoaded(for: key)

        cache.removePage(for: key)
        cache.markAsLoaded(for: key)

        #expect(!cache.isLoaded(for: key))
    }

    @Test("Clearing the cache should make every page load again")
    func removeAll() {
        let keys = ["first", "second"]
        keys.forEach {
            _ = makePage(for: $0)
            cache.markAsLoaded(for: $0)
        }

        cache.removeAll()

        #expect(!keys.contains(where: cache.isLoaded))
    }

    @Test("A page created after clearing the cache should be a new one")
    func pageAfterRemoveAll() {
        let key = "cleared"
        defer { cache.removePage(for: key) }
        let page = makePage(for: key)

        cache.removeAll()

        #expect(makePage(for: key) !== page)
    }
}
