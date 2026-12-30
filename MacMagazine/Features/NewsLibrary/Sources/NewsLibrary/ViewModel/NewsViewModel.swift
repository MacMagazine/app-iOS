import FeedLibrary
import Foundation
import NetworkLibrary
import StorageLibrary
import SwiftData
import UIComponentsLibrary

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

    @MainActor
    init(storage: Database,
         mapper: [NetworkMockData]? = nil) {
        self.feedService = .init(
            network: NetworkFactory.make(mapper: mapper),
            storage: storage
        )
    }

    @MainActor
    func getNews(status: APIStatus? = nil, page: Int = 0) async throws {
        do {
            if let status {
                self.status = status
            }
            try await feedService.getFeed(page: page)
            self.status = .done
        } catch {
            self.status = .error(reason: error.localizedDescription)
        }
    }

    @MainActor
    func reload() async {
        lastIndex = 0
        try? await getNews(status: .loading)
    }

    @MainActor
    func loadMoreIfNeeded(index: Int) {
        if index > 0,
           lastIndex <= index,
           index % threshold == 0 {
            lastIndex = index
            let page = Int(index / threshold) + 1
            Task {
                try? await getNews(status: nil, page: page)
            }
        }
    }
}
