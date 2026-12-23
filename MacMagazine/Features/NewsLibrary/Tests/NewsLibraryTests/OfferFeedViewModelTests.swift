import FeedLibrary
import Foundation
import NetworkLibrary
@testable import NewsLibrary
import Testing

@Suite("Offer feed view model")
@MainActor
struct OfferFeedViewModelTests {
    private let cache = OfferFeedCache(
        fileURL: .temporaryDirectory.appending(path: "offer-feed-\(UUID().uuidString).json")
    )

    private var online: OfferFeedService {
        let mock = NetworkMockData(api: "/api/v1/accounts/110413164839657128/statuses",
                                   filename: "offers",
                                   bundlePath: Bundle.module.resourcePath)
        return OfferFeedService(network: NetworkFactory.make(mapper: [mock]))
    }

    private var offline: OfferFeedService {
        OfferFeedService(network: NetworkFailed())
    }

    @Test("A successful load shows the offers and caches them")
    func loadCaches() async {
        let sut = OfferFeedViewModel(service: online, cache: cache)

        await sut.load()

        #expect(sut.items.map(\.title) == ["Oferta nova", "Oferta antiga"])
        #expect(sut.status == .done)
        #expect(cache.load() == sut.items)
    }

    @Test("A failure shows the cached offers without an error")
    func failureShowsCache() async {
        await OfferFeedViewModel(service: online, cache: cache).load()
        let sut = OfferFeedViewModel(service: offline, cache: cache)

        await sut.load()

        #expect(sut.items.count == 2)
        #expect(sut.status == .done)
    }

    @Test("Only with nothing to show does a failure reach the empty state")
    func failureWithoutCache() async {
        let sut = OfferFeedViewModel(service: offline, cache: cache)

        await sut.load()

        #expect(sut.items.isEmpty)
        #expect(sut.status.reason != nil)
    }
}
