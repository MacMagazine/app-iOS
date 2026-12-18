import Foundation
@preconcurrency import WebKit

/// Clears everything the web views keep on disk and in memory, except cookies.
///
/// Cookies carry the dark mode, ad removal and Disqus session, so they are kept.
public enum WebContentCache {
    @MainActor
    public static func clear() async {
        WebPageCache.shared.removeAll()
        URLCache.shared.removeAllCachedResponses()

        let types: Set<String> = [
            WKWebsiteDataTypeDiskCache,
            WKWebsiteDataTypeMemoryCache,
            WKWebsiteDataTypeOfflineWebApplicationCache,
            WKWebsiteDataTypeFetchCache
        ]
        await WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast)
    }
}
