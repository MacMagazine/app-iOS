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
        let items = try await feedViewModel.search(term: term, scope: scope, page: page)

        return items.enumerated().map { rank, item in
            var result = switch item {
            case let .post(post): post.toSearchResult()
            case let .podcast(podcast): podcast.toSearchResult()
            }
            result.websiteRank = rank
            return result
        }
    }
}
