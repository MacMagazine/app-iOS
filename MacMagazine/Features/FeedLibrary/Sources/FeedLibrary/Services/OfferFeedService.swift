import Foundation
import NetworkLibrary

public struct OfferFeedPage: Sendable {
    public let items: [OfferFeedItem]
    /// Id to request older posts, `nil` when the account has no more.
    public let nextMaxID: String?
}

public struct OfferFeedService: Sendable {
    static let host = "mastodon.social"
    /// Account id of https://mastodon.social/@mmofertas
    static let accountID = "110413164839657128"
    static let pageSize = 40

    private nonisolated(unsafe) let network: Network

    public init(network: Network? = nil) {
        self.network = network ?? NetworkFactory.make()
    }

    public func fetch(olderThan maxID: String? = nil) async throws -> OfferFeedPage {
        let data = try await network.get(url: Self.endpoint(olderThan: maxID).url, headers: [:])
        return try Self.parse(data)
    }

    static func endpoint(olderThan maxID: String?) -> Endpoint {
        var queryItems = [
            URLQueryItem(name: "limit", value: "\(pageSize)"),
            URLQueryItem(name: "exclude_replies", value: "true"),
            URLQueryItem(name: "exclude_reblogs", value: "true")
        ]
        if let maxID {
            queryItems.append(URLQueryItem(name: "max_id", value: maxID))
        }
        return Endpoint(customHost: CustomHost(host: host),
                        api: "/api/v1/accounts/\(accountID)/statuses",
                        queryItems: queryItems)
    }
}

// MARK: - Response
private struct MastodonCard: Decodable {
    let image: String?
}

private struct MastodonStatus: Decodable {
    let id: String
    let createdAt: String
    let content: String
    let card: MastodonCard?

    enum CodingKeys: String, CodingKey {
        case id, content, card
        case createdAt = "created_at"
    }
}

// MARK: - Parsing
extension OfferFeedService {
    static func parse(_ data: Data) throws -> OfferFeedPage {
        let statuses = try JSONDecoder().decode([MastodonStatus].self, from: data)
        return OfferFeedPage(
            items: statuses.compactMap(item(from:)),
            nextMaxID: statuses.count < pageSize ? nil : statuses.last?.id
        )
    }

    private static func item(from status: MastodonStatus) -> OfferFeedItem? {
        let format = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
        guard let date = try? format.parse(status.createdAt),
              let link = firstLink(in: status.content) else { return nil }

        var lines = plainText(from: status.content)
            .components(separatedBy: "\n")
            .map { $0.replacing(/https?:\/\/\S+/, with: "").trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        guard !lines.isEmpty else { return nil }
        let title = lines.removeFirst()

        return OfferFeedItem(
            id: status.id,
            title: title,
            details: lines.joined(separator: "\n"),
            date: date,
            link: link,
            imageURL: status.card?.image.flatMap(URL.init(string:))
        )
    }

    /// First link of the post, skipping mentions and hashtags.
    private static func firstLink(in html: String) -> URL? {
        html.matches(of: /<a\s[^>]*>/)
            .map { String($0.output) }
            .filter { !$0.contains("mention") && !$0.contains("hashtag") }
            .lazy
            .compactMap { tag in tag.firstMatch(of: /href="(https?:[^"]+)"/).map { decodeEntities(String($0.1)) } }
            .first
            .flatMap(URL.init(string:))
    }

    private static func plainText(from html: String) -> String {
        let text = html
            .replacing(/<br\s*\/?>/, with: "\n")
            .replacing("</p>", with: "\n")
            .replacing(/<[^>]+>/, with: "")
        return decodeEntities(text)
    }

    private static func decodeEntities(_ text: String) -> String {
        text
            .replacing("&nbsp;", with: " ")
            .replacing("&quot;", with: "\"")
            .replacing("&#39;", with: "'")
            .replacing("&apos;", with: "'")
            .replacing("&lt;", with: "<")
            .replacing("&gt;", with: ">")
            .replacing("&amp;", with: "&")
    }
}
