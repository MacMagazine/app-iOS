import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("Offers badge")
@MainActor
struct OffersBadgeTests {
    private let defaults: UserDefaults
    private let base = Date(timeIntervalSinceReferenceDate: 800_000_000)

    init() throws {
        defaults = try #require(UserDefaults(suiteName: "offers-badge-\(UUID().uuidString)"))
    }

    private func dates(_ offsets: TimeInterval...) -> [Date] {
        offsets.map { base.addingTimeInterval($0) }
    }

    @Test("Offers already there on the first run are not new")
    func firstRunStartsAtZero() {
        let sut = OffersBadge(defaults: defaults)

        sut.update(offerDates: [], isShowingOffers: false)
        sut.update(offerDates: dates(0, 10), isShowingOffers: false)

        #expect(sut.newPosts == 0)
    }

    @Test("Counts only what arrived after the newest offer already seen")
    func countsNewOffers() {
        let sut = OffersBadge(defaults: defaults)
        sut.update(offerDates: dates(0, 10), isShowingOffers: true)

        sut.update(offerDates: dates(0, 10, 20, 30), isShowingOffers: false)

        #expect(sut.newPosts == 2)
    }

    @Test("Opening the tab clears the badge, and leaving it does not bring it back")
    func openingClears() {
        let sut = OffersBadge(defaults: defaults)
        sut.update(offerDates: dates(0), isShowingOffers: false)
        sut.update(offerDates: dates(0, 10), isShowingOffers: false)
        #expect(sut.newPosts == 1)

        sut.update(offerDates: dates(0, 10), isShowingOffers: true)
        #expect(sut.newPosts == 0)

        sut.update(offerDates: dates(0, 10), isShowingOffers: false)
        #expect(sut.newPosts == 0)
    }

    @Test("Unseen offers are still counted after relaunching")
    func survivesRelaunch() {
        OffersBadge(defaults: defaults).update(offerDates: dates(0), isShowingOffers: true)
        let sut = OffersBadge(defaults: defaults)

        sut.update(offerDates: dates(0, 10), isShowingOffers: false)

        #expect(sut.newPosts == 1)
    }

    @Test("Losing the newest offer does not turn older ones into news")
    func removedOfferKeepsLastSeen() {
        let sut = OffersBadge(defaults: defaults)
        sut.update(offerDates: dates(0, 10), isShowingOffers: true)
        sut.update(offerDates: dates(0), isShowingOffers: true)

        sut.update(offerDates: dates(0, 10), isShowingOffers: false)

        #expect(sut.newPosts == 0)
    }

    @Test("Comes enabled, and turning it off hides the count for good")
    func disabling() {
        let sut = OffersBadge(defaults: defaults)
        #expect(sut.isEnabled)
        sut.update(offerDates: dates(0), isShowingOffers: true)
        sut.update(offerDates: dates(0, 10), isShowingOffers: false)

        sut.isEnabled = false

        #expect(sut.newPosts == 0)
        #expect(!OffersBadge(defaults: defaults).isEnabled)
    }

    @Test("Resetting the settings turns the count back on for good")
    func restoringDefaults() {
        let sut = OffersBadge(defaults: defaults)
        sut.isEnabled = false

        sut.restoreDefaults()

        #expect(sut.isEnabled)
        #expect(OffersBadge(defaults: defaults).isEnabled)
    }
}
