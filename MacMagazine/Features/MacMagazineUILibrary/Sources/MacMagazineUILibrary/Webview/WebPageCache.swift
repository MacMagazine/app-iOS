import WebKit

@MainActor
final class WebPageCache {
    static let shared = WebPageCache()

    private var cache: [String: WebPage] = [:]
    private var galleryHandlers: [String: GalleryStateMessageHandler] = [:]
    private var loadedKeys: Set<String> = []

    private init() {}

    func page(for key: String, configurationProvider: () -> WebPage.Configuration) -> WebPage {
        if let existing = cache[key] {
            return existing
        }
        let page = WebPage(configuration: configurationProvider())
        cache[key] = page
        return page
    }

    func page(
        for key: String,
        configurationProvider: () -> WebPage.Configuration,
        navigationDecider: some WebPage.NavigationDeciding,
        galleryStateHandler: GalleryStateMessageHandler
    ) -> WebPage {
        if let existing = cache[key] {
            return existing
        }
        let page = WebPage(
            configuration: configurationProvider(),
            navigationDecider: navigationDecider
        )
        cache[key] = page
        galleryHandlers[key] = galleryStateHandler
        return page
    }

    func galleryHandler(for key: String) -> GalleryStateMessageHandler? {
        galleryHandlers[key]
    }

    /// A page is kept from the moment it is created, so it can still be blank if its first load was interrupted.
    func isLoaded(for key: String) -> Bool {
        loadedKeys.contains(key)
    }

    func markAsLoaded(for key: String) {
        guard cache[key] != nil else { return }
        loadedKeys.insert(key)
    }

    func removePage(for key: String) {
        cache.removeValue(forKey: key)
        galleryHandlers.removeValue(forKey: key)
        loadedKeys.remove(key)
    }

    func removeAll() {
        cache.removeAll()
        galleryHandlers.removeAll()
        loadedKeys.removeAll()
    }
}
