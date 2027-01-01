import FeedLibrary
import Foundation
import MacMagazineLibrary

protocol RemoteSearchServiceProtocol {
    @MainActor func search(term: String, scope: FeedSearchScope, page: Int) async throws -> [SearchResult]
}

struct RemoteFeedSearchService: RemoteSearchServiceProtocol {
    private let feedViewModel: FeedViewModel

    @MainActor
    init(feedViewModel: FeedViewModel) {
        self.feedViewModel = feedViewModel
    }

    @MainActor
    init(storage: Database) {
        self.init(feedViewModel: FeedViewModel(storage: storage))
    }

    @MainActor
    func search(term: String, scope: FeedSearchScope, page: Int = 0) async throws -> [SearchResult] {
        let (feedResults, podcastResults) = try await feedViewModel.search(term: term, scope: scope, page: page)

        return feedResults.map { $0.toSearchResult() } + podcastResults.map { $0.toSearchResult() }
    }
}
