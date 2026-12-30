@testable import FeedLibrary
import Foundation
import MacMagazineLibrary
import StorageLibrary
import Testing

@Suite("Offer posts")
@MainActor
struct OfferPostsTests {
    private let offersKey = NewsCategory.offers.filterKey
    private let highlightsKey = NewsCategory.highlights.filterKey

    private func post(_ id: String, _ categories: [String]) -> FeedDB {
        FeedDB(postId: id, categories: categories)
    }

    @Test("A post from the offers fetch or carrying the site tag is an offer",
          arguments: [["NewsCategoryOffers"], ["Destaques", "MM Ofertas"]])
    func recognisesOffers(categories: [String]) {
        #expect(post("1", categories).isOffer)
    }

    @Test("Generic deal tags don't make a post an offer",
          arguments: [[], ["oferta", "desconto", "promoção"]])
    func ignoresGenericDealTags(categories: [String]) {
        #expect(!post("1", categories).isOffer)
    }

    @Test("Offers are left out of every news list, highlights included")
    func newsListsSkipOffers() {
        let posts = [
            post("news", []),
            post("highlight", [highlightsKey]),
            post("offer", ["MM Ofertas"]),
            post("highlightedOffer", [highlightsKey, offersKey])
        ]

        #expect(posts.listed(in: .all).map(\.postId) == ["news", "highlight"])
        #expect(posts.listed(in: .highlights).map(\.postId) == ["highlight"])
    }

    @Test("The offers list only has offers")
    func offersListHasOnlyOffers() {
        let posts = [post("news", []), post("tagged", ["MM Ofertas"]), post("fetched", [offersKey])]

        #expect(posts.listed(in: .offers).map(\.postId) == ["tagged", "fetched"])
    }

    @Test("A post that lost the offers tag is no longer an offer")
    func untaggedPostStopsBeingOffer() {
        let storage = Database(models: [FeedDB.self], inMemory: true)
        let now = Date()
        func offer(_ id: String, age: TimeInterval) -> FeedDB {
            FeedDB(postId: id, pubDate: now.addingTimeInterval(-age), categories: [offersKey, "MM Ofertas"])
        }
        storage.save(feed: [(.offers, [offer("1", age: 0), offer("2", age: 10), offer("3", age: 20)])])

        storage.save(feed: [(.offers, [offer("1", age: 0), offer("3", age: 20)])])

        let offers = storage.fetch(FeedDB.self).filter(\.isOffer)
        #expect(Set(offers.map(\.postId)) == ["1", "3"])
    }
}
