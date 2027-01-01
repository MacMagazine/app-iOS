import Foundation
import MacMagazineLibrary
import SwiftUI
@preconcurrency import WebKit

public struct MMWebView: View {
    @Environment(\.removeAds) private var removeAds
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.dismiss) private var dismiss
    @Environment(\.isPresented) private var isPresented

    @State private var commentsURL = ""
    @State private var internalLinkURL: URL?
    @State private var walletPassURL: URL?
    @State private var page: WebPage?
    @State private var navigationDecider = MMNavigationDecider()
    @State private var galleryStateHandler = GalleryStateMessageHandler()
    @State private var isGalleryOpen = false
    @State private var reloadID = UUID()
    @State private var hasLoaded = false
    @State private var appliedColorScheme: ColorScheme?

    private let zoom = ContentZoom.shared
    private let url: String?
    private let cacheKey: String?

    public init(
        url: String?,
        cacheKey: String? = nil
    ) {
        self.url = url
        self.cacheKey = cacheKey
    }

    public var body: some View {
        ManagedWebView(
            style: .init(
                ignoredSafeAreaEdges: [.top, .bottom],
                backForwardGesturesDisabled: true
            ),
            pageProvider: { await makePage() },
            loadAction: makeLoadAction(),
            onColorSchemeChange: { _, newScheme in
                await updateCookies(for: newScheme)
            },
            retryAction: reloadFromScratch,
            refreshAction: { page in
                await reloadFromOrigin(page)
            },
            heldTapAction: openComments,
            page: $page,
            reloadTrigger: reloadID
        )
        .interactivePopGesture(enabled: !isGalleryOpen)
        .navigationDestination(item: $internalLinkURL) { url in
            LinkedPostView(url: url)
        }
        .slidingSheet(isPresented: !commentsURL.isEmpty,
                      size: DisqusSheet.size,
                      onDismiss: { commentsURL = "" }, content: {
            DisqusSheet(commentsURL: commentsURL) {
                commentsURL = ""
            }
        })
        .sheet(isPresented: Binding(get: { walletPassURL != nil },
                                    set: { _ in walletPassURL = nil })) {
            if let walletPassURL {
                WalletPassSheet(url: walletPassURL) {
                    self.walletPassURL = nil
                }
            }
        }
        .onChange(of: colorScheme) { _, newScheme in
            guard WebViewLoadPolicy.shouldHandleColorSchemeChange(scenePhase: scenePhase) else { return }
            applyColorScheme(newScheme)
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active,
               WebViewLoadPolicy.needsColorSchemeReconciliation(current: colorScheme,
                                                                applied: appliedColorScheme) {
                applyColorScheme(colorScheme)
            }
        }
        .task(id: TextSizeTrigger(size: typeSize, hasPage: page != nil)) { await applyTextSize() }
        .refreshCommand { refresh() }
        .pageCommands(url: url, title: page?.title ?? "", goBack: isPresented ? { dismiss() } : nil)
        .onChange(of: zoom.level) { applyZoom() }
        .onChange(of: page?.isLoading) { _, isLoading in
            if isLoading == false { applyZoom() }
        }
        .onChange(of: removeAds) {
            reloadFromScratch()
        }
    }
}

private struct TextSizeTrigger: Equatable {
    let size: DynamicTypeSize
    let hasPage: Bool
}

// MARK: - Setup

private extension MMWebView {
    func reloadFromScratch() {
        if let cacheKey {
            WebPageCache.shared.removePage(for: cacheKey)
        }
        isGalleryOpen = false
        page = nil
        hasLoaded = false
        reloadID = UUID()
    }

    func applyColorScheme(_ scheme: ColorScheme) {
        appliedColorScheme = scheme
        isGalleryOpen = false
        page?.reload()
    }

    /// The site only reads the text size while loading. The wait avoids a reload for each step of the settings slider.
    func applyTextSize() async {
        guard let page else { return }
        guard let appliedSize = WebPageTextSizes.shared.size(of: page) else {
            WebPageTextSizes.shared.set(typeSize, for: page)
            return
        }
        guard appliedSize != typeSize else { return }

        try? await Task.sleep(for: .milliseconds(300))
        guard !Task.isCancelled else { return }
        await updateCookies(for: colorScheme)
        WebPageTextSizes.shared.set(typeSize, for: page)
        isGalleryOpen = false
        page.reload()
    }

    /// There is nothing to reload in a page whose first load failed or was interrupted.
    func refresh() {
        if hasLoaded || cacheKey.map(WebPageCache.shared.isLoaded) == true {
            page?.reload()
        } else {
            reloadID = UUID()
        }
    }

    /// The page can be cached or reloaded after the level changed, so its initial script is not enough.
    func applyZoom() {
        guard ContentZoom.isAvailable, let page else { return }
        Task {
            _ = try? await page.callJavaScript(MMWebViewUserScripts.zoomSource(level: ContentScale.factor))
        }
    }

    func openComments(on page: WebPage, in area: CGRect) {
        Task {
            _ = try? await page.callJavaScript(MMWebViewUserScripts.clickCommentsSource(in: area))
        }
    }

    func reloadFromOrigin(_ page: WebPage) async {
        do {
            for try await event in page.reload(fromOrigin: true) {
                if case .finished = event { return }
            }
        } catch {
            return
        }
    }

    func makeLoadAction() -> (@MainActor (WebPage) async throws -> Void)? {
        guard let cacheKey else { return urlLoadAction() }
        if WebPageCache.shared.isLoaded(for: cacheKey) {
            return nil
        }
        return urlLoadAction()
    }

    func urlLoadAction() -> @MainActor (WebPage) async throws -> Void {
        return { page in
            guard let url = self.url, let requestURL = URL(string: url) else { return }
            for try await event in page.load(URLRequest(url: requestURL)) {
                if case .finished = event {
                    hasLoaded = true
                    if let cacheKey { WebPageCache.shared.markAsLoaded(for: cacheKey) }
                    try? await Task.sleep(for: .milliseconds(50))
                    return
                }
            }
        }
    }

    func makePage() async -> WebPage? {
        guard let url, URL(string: url) != nil else { return nil }

        navigationDecider.onOpenComments = { [self] slug in commentsURL = slug }
        navigationDecider.onOpenInternalLink = { [self] url in internalLinkURL = url }
        navigationDecider.onOpenWalletPass = { [self] url in walletPassURL = url }
        galleryStateHandler.onGalleryStateChange = { [self] isOpen in isGalleryOpen = isOpen }

        let configuration = makeConfiguration()
        let page: WebPage

        if let cacheKey {
            page = WebPageCache.shared.page(
                for: cacheKey,
                configurationProvider: { configuration },
                navigationDecider: navigationDecider,
                galleryStateHandler: galleryStateHandler
            )
            WebPageCache.shared.galleryHandler(for: cacheKey)?
                .onGalleryStateChange = { [self] isOpen in isGalleryOpen = isOpen }
        } else {
            page = WebPage(
                configuration: configuration,
                navigationDecider: navigationDecider
            )
        }

        page.customUserAgent = Utils.userAgent

        let cookies = makeCookies(using: colorScheme)
        let cookieStore = configuration.websiteDataStore.httpCookieStore
        for cookie in cookies {
            await cookieStore.setCookie(cookie)
        }

        appliedColorScheme = colorScheme
        return page
    }

    func makeConfiguration() -> WebPage.Configuration {
        let configuration = WebPage.Configuration()
        let contentController = configuration.userContentController

        if ContentZoom.isAvailable {
            contentController.addUserScript(MMWebViewUserScripts.zoom(level: ContentScale.factor))
        }
        contentController.addUserScript(MMWebViewUserScripts.hideSiteHeader)
        if ProcessInfo.processInfo.isiOSAppOnMac {
            contentController.addUserScript(MMWebViewUserScripts.wideMargins)
        }
        contentController.addUserScript(MMWebViewUserScripts.disableGallery)
        contentController.addUserScript(MMWebViewUserScripts.disableNewGallery)
        contentController.addUserScript(MMWebViewUserScripts.removeBackToBlog)
        contentController.addUserScript(MMWebViewUserScripts.galleryStateObserver)
        contentController.addUserScript(MMWebViewUserScripts.optionalYouTubeCaptions)
        VideoResolutionMessageHandler.shared.install(on: contentController)
        #if targetEnvironment(simulator)
        contentController.addUserScript(MMWebViewUserScripts.hideUnplayableCodecs)
        #endif
        contentController.add(galleryStateHandler, name: GalleryStateMessageHandler.handlerName)

        return configuration
    }

    func makeCookies(using colorScheme: ColorScheme) -> [HTTPCookie] {
        Cookies.makeCookies(
            darkMode: Utils.isDarkMode(for: colorScheme),
            removeAds: removeAds
        )
    }

    func updateCookies(for colorScheme: ColorScheme) async {
        let cookies = makeCookies(using: colorScheme)
        let cookieStore = WKWebsiteDataStore.default().httpCookieStore
        for cookie in cookies {
            await cookieStore.setCookie(cookie)
        }
    }

}
