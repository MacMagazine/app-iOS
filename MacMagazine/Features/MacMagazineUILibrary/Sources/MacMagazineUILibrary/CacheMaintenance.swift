import Foundation
import Kingfisher

/// Keeps the caches the app accumulates from growing without bound.
public enum CacheMaintenance {
    static let imageCacheLimitInBytes: Int64 = 200 * 1_024 * 1_024
    static let imageCacheFolderName = "com.onevcat.Kingfisher.ImageCache.default"

    @MainActor
    public static func run() async {
        await WebCacheCleanupSchedule().runIfNeeded {
            await WebContentCache.clear(.cache)
        }
        await trimImageCache()
    }

    public static func clearImages() async {
        await ImageCache.default.clearCache()
    }

    @concurrent
    private static func trimImageCache() async {
        DiskCacheTrimmer(
            directory: URL.cachesDirectory.appending(path: imageCacheFolderName),
            limitInBytes: imageCacheLimitInBytes
        ).trim()
    }
}
