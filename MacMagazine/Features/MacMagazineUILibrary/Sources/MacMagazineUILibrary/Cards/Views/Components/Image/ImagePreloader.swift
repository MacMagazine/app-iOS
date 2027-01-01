import Foundation
import Kingfisher
import UIKit

/// Downloads images to the cache `RetryingAsyncImage` reads from, so they are ready when a screen opens.
public enum ImagePreloader {
    public static func preload(_ urls: [URL]) {
        guard !urls.isEmpty else { return }
        ImagePrefetcher(urls: urls, options: [.cacheOriginalImage, .alsoPrefetchToMemory]).start()
    }

    /// The image with at most `side` pixels on each side, from the cache when it is there.
    public static func image(at url: URL, side: CGFloat) async -> UIImage? {
        let size = CGSize(width: side, height: side)
        let options: KingfisherOptionsInfo = [
            .processor(DownsamplingImageProcessor(size: size)),
            .cacheOriginalImage,
            .retryStrategy(DelayRetryStrategy(maxRetryCount: 3, retryInterval: .seconds(2)))
        ]
        return try? await KingfisherManager.shared.retrieveImage(with: url, options: options).image
    }
}
