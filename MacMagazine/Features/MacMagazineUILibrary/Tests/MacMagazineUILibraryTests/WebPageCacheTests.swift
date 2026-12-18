@testable import MacMagazineUILibrary
import Testing
import WebKit

@Suite("WebPageCache Tests")
@MainActor
struct WebPageCacheTests {

    @Test("removeAll should drop every cached page")
    func removeAllDropsEveryPage() {
        let sut = WebPageCache.shared
        _ = sut.page(for: "test-a", configurationProvider: { WebPage.Configuration() })
        _ = sut.page(for: "test-b", configurationProvider: { WebPage.Configuration() })
        #expect(sut.hasPage(for: "test-a"))
        #expect(sut.hasPage(for: "test-b"))

        sut.removeAll()

        #expect(!sut.hasPage(for: "test-a"))
        #expect(!sut.hasPage(for: "test-b"))
    }

    @Test("removeAll should be a no-op when the cache is empty")
    func removeAllOnEmptyCache() {
        WebPageCache.shared.removeAll()
        WebPageCache.shared.removeAll()

        #expect(!WebPageCache.shared.hasPage(for: "anything"))
    }
}
