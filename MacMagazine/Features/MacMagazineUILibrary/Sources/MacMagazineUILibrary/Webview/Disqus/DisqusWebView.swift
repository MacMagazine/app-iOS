import MacMagazineLibrary
import SwiftUI
@preconcurrency import WebKit

// MARK: - Disqus Sheet

struct DisqusSheet: View {
    /// The size the system gives to a form, times the zoom of the content, so that larger content does not get
    /// less room.
    static var size: CGSize {
        CGSize(width: 620 * ContentScale.factor, height: 695 * ContentScale.factor)
    }

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.iPad) private var iPad

    @State private var viewStatus = WebViewStatus.idle
    @State private var newWindowHandler = DisqusNewWindowHandler()
    @State private var page: WebPage?
    @State private var loginURL: URL?

    private let zoom = ContentZoom.shared
    let commentsURL: String
    let onDismiss: () -> Void

    var body: some View {
        NavigationStack {
            ZStack {
                if let page {
                    WebView(page)
                        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
                        .webViewBackForwardNavigationGestures(.disabled)
                        .opacity(viewStatus == .done ? 1 : 0)
                }
                WebViewStatusOverlay(status: viewStatus, retryAction: reloadPage)
            }
            .navigationTitle("Comentários")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: { onDismiss() },
                           label: { Image(systemName: "xmark") })
                    .tint(.primary)
                    .keyboardShortcut(loginURL == nil ? .cancelAction : nil)
                    .accessibilityLabel("Fechar")
                }
            }
        }
        .presentationDragIndicator(iPad ? .hidden : .visible)
        .presentationSizing(.form)
        .task {
            configureNewWindowHandler()
            await setupPage()
            await loadContent()
        }
        .onChange(of: colorScheme) {
            reloadPage()
        }
        .onChange(of: zoom.level) { page?.applyPageScale() }
        .sheet(isPresented: Binding(
            get: { loginURL != nil },
            set: { if !$0 { loginURL = nil } }
        )) {
            if let loginURL {
                NavigationStack {
                    DisqusLoginWebView(
                        url: loginURL,
                        dataStore: DisqusDataStore.shared,
                        onLoginSuccess: {
                            Task {
                                await Cookies.saveDisqusCookies(
                                    from: DisqusDataStore.shared.httpCookieStore
                                )
                            }
                            self.loginURL = nil
                            reloadPage()
                        }
                    )
                    .navigationTitle("Login")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button(action: { self.loginURL = nil },
                                   label: { Image(systemName: "xmark") })
                            .tint(.primary)
                            .accessibilityLabel("Fechar")
                        }
                    }
                }
            }
        }
    }
}

// MARK: - Private Helpers

private extension DisqusSheet {
    func configureNewWindowHandler() {
        newWindowHandler.onNewWindow = { url in
            loginURL = url
        }
    }

    func setupPage() async {
        var configuration = WebPage.Configuration()
        configuration.websiteDataStore = DisqusDataStore.shared

        await Cookies.restoreDisqusCookies(
            to: DisqusDataStore.shared.httpCookieStore
        )

        let contentController = configuration.userContentController
        contentController.addUserScript(MMWebViewUserScripts.interceptNewWindows)
        contentController.add(newWindowHandler, name: "newWindowHandler")
        contentController.addPageScale()

        page = WebPage(configuration: configuration)
    }

    func reloadPage() {
        Task {
            await loadContent()
        }
    }

    func loadContent() async {
        guard let page, let pageURL = DisqusHTMLBuilder.pageURL else { return }
        let html = DisqusHTMLBuilder.makeHTML(
            commentsURL: commentsURL,
            colorScheme: colorScheme
        )
        viewStatus = .loading
        do {
            for try await event in page.load(html: html, baseURL: pageURL) {
                if case .finished = event {
                    page.applyPageScale()
                    viewStatus = .done
                    return
                }
            }
        } catch {
            viewStatus = .error(WebViewFailure(error))
        }
    }
}

// MARK: - Page Scale

private extension WKUserContentController {
    func addPageScale() {
        guard ContentZoom.isAvailable else { return }
        addUserScript(MMWebViewUserScripts.pageScale(level: ContentScale.factor))
    }
}

private extension WebPage {
    /// The page can be reloaded after the level changed, so its initial script is not enough.
    func applyPageScale() {
        guard ContentZoom.isAvailable else { return }
        Task {
            _ = try? await callJavaScript(MMWebViewUserScripts.pageScaleSource(level: ContentScale.factor))
        }
    }
}

// MARK: - Disqus Login WebView

private struct DisqusLoginWebView: View {
    @State private var loginPage = WebPage()

    let url: URL
    let dataStore: WKWebsiteDataStore
    let onLoginSuccess: @MainActor () -> Void

    var body: some View {
        WebView(loginPage)
            .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
            .task {
                var configuration = WebPage.Configuration()
                configuration.websiteDataStore = dataStore
                configuration.userContentController.addPageScale()
                let page = WebPage(configuration: configuration)
                loginPage = page
                page.load(URLRequest(url: url))
            }
            .onChange(of: loginPage.url) { _, newURL in
                if let path = newURL?.path, path.contains("/next/login-success") {
                    onLoginSuccess()
                }
            }
    }
}
