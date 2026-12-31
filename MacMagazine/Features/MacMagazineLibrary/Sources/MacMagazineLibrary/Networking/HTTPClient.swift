import Foundation

/// Downloads data from the website and from the other services the app reads.
public struct HTTPClient: Sendable {
    typealias Fetch = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    public static let live = checkingStatus { try await session.data(for: $0) }

    /// One session for the whole app, so requests to the same server share a connection.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.requestCachePolicy = .reloadIgnoringLocalAndRemoteCacheData
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }()

    private let download: @Sendable (URL) async throws -> Data

    public init(download: @escaping @Sendable (URL) async throws -> Data) {
        self.download = download
    }

    public func get(_ url: URL) async throws -> Data {
        try await download(url)
    }

    public func get(_ endpoint: Endpoint) async throws -> Data {
        try await download(endpoint.url)
    }
}

extension HTTPClient {
    static func checkingStatus(of fetch: @escaping Fetch) -> HTTPClient {
        HTTPClient { url in
            let (data, response) = try await fetch(URLRequest(url: url))
            guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
            guard 200...299 ~= response.statusCode else { throw HTTPError.status(response.statusCode) }
            return data
        }
    }
}
