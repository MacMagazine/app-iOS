import Foundation
import MacMagazineLibrary
import NetworkLibrary

final class NetworkService: Sendable {
    private nonisolated(unsafe) let network: Network

    init(network: Network? = nil) {
        self.network = network ?? NetworkFactory.make()
    }
}

extension NetworkService {
    func fetch(category: NewsCategory, page: Int) async throws -> Data {
        do {
            let endpoint = Endpoint.posts(paged: page, query: category.query)
            return try await network.get(url: endpoint.url, headers: [:])
        } catch {
            throw error
        }
    }

    func fetch(publishedWith permalink: PostPermalink, page: Int) async throws -> Data {
        let endpoint = Endpoint.posts(publishedWith: permalink, paged: page)
        return try await network.get(url: endpoint.url, headers: [:])
    }

    func search(term: String, scope: FeedSearchScope, page: Int) async throws -> Data {
        do {
            let endpoint = Endpoint.search(term: term, scope: scope, paged: page)
            return try await network.get(url: endpoint.url, headers: [:])
        } catch {
            throw error
        }
    }

    func fetchMostViewed(page: Int) async throws -> Data {
        try await network.get(url: Endpoint.mostViewed(paged: page).url, headers: [:])
    }
}
