import FeedLibrary
import Foundation
import MacMagazineLibrary
import SwiftData

@Observable
class NewsViewModel {
    var options: Options = .home
    var status: APIStatus = .idle
    private var storedSelectedNews: FeedDB?

    /// The post being read, or `nil` once it has been deleted from the database.
    /// Reading properties of a deleted SwiftData model traps, so views must never see it.
    var selectedNews: FeedDB? {
        get {
            guard let post = storedSelectedNews, post.modelContext != nil, !post.isDeleted else { return nil }
            return post
        }
        set { storedSelectedNews = newValue }
    }

    enum Options: Equatable {
        case home
        case search(text: String)
    }

    private let feedService: FeedViewModel
    private let threshold = 16
    private var lastIndex = 0

    /// Whether the list is moving. Not observed, so the list isn't rebuilt each time it starts or stops.
    @ObservationIgnored var isScrolling = false

    private enum ScrollPause {
        static let interval = Duration.milliseconds(50)
        static let maximumChecks = 40
    }

    @MainActor
    init(storage: Database,
         client: HTTPClient = .live) {
        self.feedService = .init(
            client: client,
            storage: storage
        )
    }

    @MainActor
    func getNews(status: APIStatus? = nil, page: Int = 0) async throws {
        do {
            if let status {
                self.status = status
            }
            try await feedService.getFeed(page: page) { [weak self] in
                guard page > 0 else { return }
                await self?.scrollPause()
            }
            self.status = .done
        } catch {
            self.status = .error(reason: error.localizedDescription)
        }
    }

    /// Older posts go in when the list stops, so they don't interrupt the movement, or after 2 seconds of it.
    @MainActor
    private func scrollPause() async {
        for _ in 0..<ScrollPause.maximumChecks where isScrolling {
            try? await Task.sleep(for: ScrollPause.interval)
        }
    }

    @MainActor
    func reload() async {
        lastIndex = 0
        try? await getNews(status: .loading)
    }

    @MainActor
    func loadMoreIfNeeded(index: Int) {
        if index > lastIndex,
           index % threshold == 0,
           feedService.status != .loading {
            lastIndex = index
            let page = Int(index / threshold) + 1
            Task {
                try? await getNews(status: nil, page: page)
                if case .error = feedService.status, lastIndex == index {
                    lastIndex = index - 1
                }
            }
        }
    }
}
