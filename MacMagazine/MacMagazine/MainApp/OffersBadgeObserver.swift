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
    @Query(sort: \FeedDB.pubDate, order: .reverse) private var posts: [FeedDB]

    let isShowingOffers: Bool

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
