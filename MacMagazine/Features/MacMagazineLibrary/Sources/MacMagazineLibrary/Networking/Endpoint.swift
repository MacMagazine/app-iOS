import Foundation

/// Address of a request, on the MacMagazine website unless another host is given.
public struct Endpoint: Sendable, Equatable {
    public static let website = "macmagazine.com.br"

    public let host: String
    public let path: String
    public let queryItems: [URLQueryItem]

    public init(host: String = Endpoint.website, path: String, queryItems: [URLQueryItem] = []) {
        self.host = host
        self.path = path
        self.queryItems = queryItems
    }

    public var url: URL {
        get throws {
            var components = URLComponents()
            components.scheme = "https"
            components.host = host
            components.path = path
            if !queryItems.isEmpty {
                components.queryItems = queryItems
                // `URLComponents` leaves "+" as it is, and servers read it as a space.
                components.percentEncodedQuery = components.percentEncodedQuery?.replacing("+", with: "%2B")
            }
            guard let url = components.url else { throw URLError(.badURL) }
            return url
        }
    }
}
