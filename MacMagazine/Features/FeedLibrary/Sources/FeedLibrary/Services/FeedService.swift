import Foundation
import MacMagazineLibrary

/// Downloads and reads the feeds of the website.
struct FeedService: Sendable {
    private let client: HTTPClient

    init(client: HTTPClient) {
        self.client = client
    }

    func posts(of category: NewsCategory, page: Int, parseFullContent: Bool = false) async throws -> [XMLPost] {
        try await posts(
            from: .posts(paged: page, query: category.query),
            page: page,
            category: category.filterKey,
            parseFullContent: parseFullContent
        )
    }

    func posts(publishedWith permalink: PostPermalink, page: Int) async throws -> [XMLPost] {
        try await posts(
            from: .posts(publishedWith: permalink, paged: page),
            page: page,
            category: NewsCategory.news.filterKey
        )
    }

    func search(term: String, scope: FeedSearchScope, page: Int) async throws -> [XMLPost] {
        try await posts(from: .search(term: term, scope: scope, paged: page), page: page, category: "")
    }

    func mostViewed(page: Int) async throws -> [XMLPost] {
        try await posts(from: .mostViewed(paged: page), page: page, category: NewsCategory.news.filterKey)
    }
}

private extension FeedService {
    /// The website answers 404 to the pages after the last one, which only means there are no more posts.
    func posts(
        from endpoint: Endpoint,
        page: Int,
        category: String,
        parseFullContent: Bool = false
    ) async throws -> [XMLPost] {
        let data: Data
        do {
            data = try await client.get(endpoint)
        } catch HTTPError.status(404) where page > 1 {
            return []
        }
        return try await Self.parse(data, category: category, parseFullContent: parseFullContent)
    }

    @concurrent
    static func parse(_ data: Data, category: String, parseFullContent: Bool) async throws -> [XMLPost] {
        do {
            return try await withCheckedThrowingContinuation { continuation in
                let parser = XMLParser(data: data)
                let apiParser = APIXMLParser(
                    category: category,
                    parseFullContent: parseFullContent,
                    continuation: continuation
                )
                parser.delegate = apiParser
                parser.parse()
            }
        } catch {
            throw HTTPError.unreadableContent
        }
    }
}
