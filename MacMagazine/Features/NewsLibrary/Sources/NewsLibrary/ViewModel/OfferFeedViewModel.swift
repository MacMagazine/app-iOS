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
    private let cache: OfferFeedCache

    public init(service: OfferFeedService = OfferFeedService(), cache: OfferFeedCache = OfferFeedCache()) {
        self.service = service
        self.cache = cache
    }

    /// Refreshes the newest offers. A failure keeps whatever is already on screen, without any warning.
    func load() async {
        if items.isEmpty {
            items = cache.load()
            status = items.isEmpty ? .loading : .done
        }
        do {
            merge(try await service.fetch())
            status = .done
            try? cache.save(items)
        } catch {
            if !items.isEmpty {
                status = .done
            } else if Task.isCancelled {
                status = .idle
            } else {
                status = .error(reason: error.localizedDescription)
            }
        }
    }

    /// Older pages already loaded stay on screen only when they continue right after the new first page.
    private func merge(_ page: OfferFeedPage) {
        if nextMaxID != nil,
           let last = page.items.last,
           let index = items.firstIndex(where: { $0.id == last.id }) {
            let older = items.suffix(from: index + 1)
            if !older.isEmpty {
                items = page.items + older
                return
            }
        }
        items = page.items
        nextMaxID = page.nextMaxID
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
