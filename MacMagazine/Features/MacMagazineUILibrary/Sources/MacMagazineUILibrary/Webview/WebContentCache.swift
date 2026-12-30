import Foundation
@preconcurrency import WebKit

public enum WebContentScope: Sendable {
    /// Disk and memory caches only. Cookies (dark mode, ad removal, Disqus session) are kept.
    case cache
    /// Everything the web views store, including cookies and the Disqus session.
    case everything
}

public enum WebContentCache {
    @MainActor
    public static func clear(_ scope: WebContentScope = .cache) async {
        WebPageCache.shared.removeAll()
        URLCache.shared.removeAllCachedResponses()

        switch scope {
        case .cache:
            let types: Set<String> = [
                WKWebsiteDataTypeDiskCache,
                WKWebsiteDataTypeMemoryCache,
                WKWebsiteDataTypeOfflineWebApplicationCache,
                WKWebsiteDataTypeFetchCache
            ]
            await WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast)
        case .everything:
            let types = WKWebsiteDataStore.allWebsiteDataTypes()
            await WKWebsiteDataStore.default().removeData(ofTypes: types, modifiedSince: .distantPast)
            await DisqusDataStore.shared.removeData(ofTypes: types, modifiedSince: .distantPast)
        }
    }
}
