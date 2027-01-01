import FeedLibrary
import MacMagazineLibrary

protocol TrendingServiceProtocol {
    @MainActor func trending() async throws -> [TrendingPost]
}

struct TrendingService: TrendingServiceProtocol {
    private let feedViewModel: FeedViewModel

    @MainActor
    init(storage: Database) {
        self.feedViewModel = FeedViewModel(storage: storage)
    }

    @MainActor
    func trending() async throws -> [TrendingPost] {
        try await feedViewModel.trending()
    }
}
