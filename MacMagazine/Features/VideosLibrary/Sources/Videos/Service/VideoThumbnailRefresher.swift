import Foundation
import Kingfisher
import UIKit

/// Replaces cached thumbnails that were changed on YouTube.
///
/// YouTube keeps the same address when a thumbnail changes, so the image cache never notices it.
/// The `ETag` sent with the image does change. Asking with the last one seen costs no API quota
/// and brings no image back when nothing changed.
@MainActor
@Observable
final class VideoThumbnailRefresher {
    static let shared = VideoThumbnailRefresher()

    /// Changes whenever the visible thumbnails should be checked again.
    private(set) var generation = 0
    private var versions: [URL: Int] = [:]

    @ObservationIgnored private var lastChecks: [URL: Date] = [:]
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let cache: ThumbnailCache
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let fetch: @Sendable (URLRequest) async throws -> (Data, URLResponse)

    private static let etagsKey = "videoThumbnailETags"
    // The time YouTube's servers may keep answering with the previous image.
    private static let interval: TimeInterval = 5 * 60

    init(
        defaults: UserDefaults = .standard,
        cache: ThumbnailCache = .kingfisher,
        now: @escaping () -> Date = { Date() },
        fetch: @escaping @Sendable (URLRequest) async throws -> (Data, URLResponse) = { try await URLSession.shared.data(for: $0) }
    ) {
        self.defaults = defaults
        self.cache = cache
        self.now = now
        self.fetch = fetch
    }

    func version(of url: URL?) -> Int {
        url.flatMap { versions[$0] } ?? 0
    }

    func recheck() {
        lastChecks.removeAll()
        generation += 1
    }

    /// A failure keeps the current image, and the next check tries again.
    func refresh(_ url: URL) async {
        guard cache.contains(url), !wasCheckedRecently(url) else { return }

        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        if let etag = etag(for: url) {
            request.setValue(etag, forHTTPHeaderField: "If-None-Match")
        }

        guard let (data, response) = try? await fetch(request),
              let response = response as? HTTPURLResponse else { return }

        switch response.statusCode {
        case 200:
            guard await cache.store(data, url) else { return }
            save(etag: response.value(forHTTPHeaderField: "ETag"), for: url)
            versions[url, default: 0] += 1
            lastChecks[url] = now()
        case 304:
            lastChecks[url] = now()
        default:
            return
        }
    }
}

private extension VideoThumbnailRefresher {
    func wasCheckedRecently(_ url: URL) -> Bool {
        guard let lastCheck = lastChecks[url] else { return false }
        return now().timeIntervalSince(lastCheck) < Self.interval
    }

    func etag(for url: URL) -> String? {
        defaults.dictionary(forKey: Self.etagsKey)?[url.absoluteString] as? String
    }

    func save(etag: String?, for url: URL) {
        var etags = defaults.dictionary(forKey: Self.etagsKey) ?? [:]
        etags[url.absoluteString] = etag
        defaults.set(etags, forKey: Self.etagsKey)
    }
}

// MARK: - Cache -

/// Access to the image cache the video cards read from.
@MainActor
struct ThumbnailCache {
    let contains: (URL) -> Bool
    let store: (Data, URL) async -> Bool

    static let kingfisher = ThumbnailCache(
        contains: { ImageCache.default.isCached(forKey: $0.cacheKey) },
        store: { data, url in
            guard let image = UIImage(data: data) else { return false }
            do {
                try await ImageCache.default.store(image, original: data, forKey: url.cacheKey)
                return true
            } catch {
                return false
            }
        }
    )
}
