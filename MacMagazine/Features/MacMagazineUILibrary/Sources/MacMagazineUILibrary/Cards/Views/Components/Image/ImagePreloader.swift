import Foundation
import Kingfisher

/// Downloads images to the cache `RetryingAsyncImage` reads from, so they are ready when a screen opens.
public enum ImagePreloader {
    public static func preload(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        ImagePrefetcher(urls: urls, options: [.cacheOriginalImage, .alsoPrefetchToMemory]).start()
    }
}
