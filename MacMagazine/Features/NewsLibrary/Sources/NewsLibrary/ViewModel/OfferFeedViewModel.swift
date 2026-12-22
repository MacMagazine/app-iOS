import FeedLibrary
import Foundation
import UIComponentsLibrary

@Observable
@MainActor
public final class OfferFeedViewModel {
    private(set) var items: [OfferFeedItem] = []
    private(set) var status: APIStatus = .idle

    private var nextMaxID: String?
    private var isLoadingMore = false
    private let service: OfferFeedService

    public init(service: OfferFeedService = OfferFeedService()) {
        self.service = service
    }

    func load() async {
        if items.isEmpty {
            status = .loading
        }
        do {
            let page = try await service.fetch()
            items = page.items
            nextMaxID = page.nextMaxID
            status = .done
        } catch is CancellationError {
            status = items.isEmpty ? .idle : .done
        } catch {
            status = items.isEmpty ? .error(reason: error.localizedDescription) : .done
        }
    }

    /// Loads the next page when `item` is the last one on screen.
    func loadMore(after item: OfferFeedItem) async {
        guard item.id == items.last?.id, let maxID = nextMaxID, !isLoadingMore else { return }
        isLoadingMore = true
        defer { isLoadingMore = false }

        guard let page = try? await service.fetch(olderThan: maxID) else { return }
        items += page.items.filter { new in !items.contains { $0.id == new.id } }
        nextMaxID = page.nextMaxID
    }
}
