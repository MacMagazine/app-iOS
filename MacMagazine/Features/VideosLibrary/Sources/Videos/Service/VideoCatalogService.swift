import Foundation

protocol VideoCatalogServiceProtocol: Sendable {
    /// The videos of the last download, or an empty list.
    func saved() async -> [Video]
    /// The published videos, or `nil` when they are the ones already saved.
    func latest() async throws -> [Video]?
    func clear() async
}

/// Downloads the list of every video of the channel, which the website prepares.
///
/// Asking YouTube from each device would use up the daily quota of its API.
struct VideoCatalogService: VideoCatalogServiceProtocol {
    typealias Fetch = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    static let address = "https://macmagazine.com.br/feed/?mm-videos=1"

    private let folder: URL
    private let fetch: Fetch

    private var file: URL { folder.appending(path: "videos.json") }
    private var etagFile: URL { folder.appending(path: "videos.etag") }

    init(
        folder: URL = .cachesDirectory.appending(path: "VideoCatalog"),
        fetch: @escaping Fetch = { try await URLSession.shared.data(for: $0) }
    ) {
        self.folder = folder
        self.fetch = fetch
    }

    @concurrent
    func saved() async -> [Video] {
        guard let data = try? Data(contentsOf: file) else { return [] }
        return (try? VideoCatalogContent.videos(in: data)) ?? []
    }

    @concurrent
    func latest() async throws -> [Video]? {
        guard let url = URL(string: Self.address) else { throw URLError(.badURL) }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 30)
        if FileManager.default.fileExists(atPath: file.path()),
           let etag = try? String(contentsOf: etagFile, encoding: .utf8) {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }

        let (data, response) = try await fetch(request)
        guard let response = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        switch response.statusCode {
        case 200:
            let videos = try VideoCatalogContent.videos(in: data)
            guard !videos.isEmpty else { throw URLError(.zeroByteResource) }
            save(data, etag: response.value(forHTTPHeaderField: "ETag"))
            return videos
        case 304:
            return nil
        default:
            throw URLError(.badServerResponse)
        }
    }

    @concurrent
    func clear() async {
        try? FileManager.default.removeItem(at: folder)
    }
}

private extension VideoCatalogService {
    /// Not saving only means downloading the list again next time. The old tag goes first, since it must
    /// never be left describing another list.
    func save(_ data: Data, etag: String?) {
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try? FileManager.default.removeItem(at: etagFile)
        guard (try? data.write(to: file, options: .atomic)) != nil else { return }
        try? etag?.write(to: etagFile, atomically: true, encoding: .utf8)
    }
}
