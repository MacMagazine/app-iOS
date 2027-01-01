import FeedLibrary
import MacMagazineLibrary
import SwiftData
import SwiftUI

/// Keeps the offers badge up to date. It has its own query so that post changes don't redraw the whole tab bar.
struct OffersBadgeObserver: View {
    private struct Snapshot: Equatable {
        let offerDates: [Date]
        let isShowingOffers: Bool
    }

    @Environment(OffersBadge.self) private var offersBadge
    @Query(Self.recentPosts) private var posts: [FeedDB]

    let isShowingOffers: Bool

    /// New offers are always among the latest posts, and reading all the stored ones interrupts the scrolling.
    private static var recentPosts: FetchDescriptor<FeedDB> {
        var descriptor = FetchDescriptor<FeedDB>(sortBy: [SortDescriptor(\.pubDate, order: .reverse)])
        descriptor.fetchLimit = 200
        return descriptor
    }

    var body: some View {
        Color.clear
            .accessibilityHidden(true)
            .onChange(of: snapshot, initial: true) { _, new in
                offersBadge.update(offerDates: new.offerDates, isShowingOffers: new.isShowingOffers)
            }
    }

    private var snapshot: Snapshot {
        Snapshot(
            offerDates: posts.listed(in: .offers).map(\.pubDate),
            isShowingOffers: isShowingOffers
        )
    }
}
