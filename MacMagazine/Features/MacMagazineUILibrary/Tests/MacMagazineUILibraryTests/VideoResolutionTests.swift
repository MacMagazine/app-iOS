@testable import MacMagazineUILibrary
import Testing
import WebKit

@Suite("Video Resolution")
@MainActor
struct VideoResolutionTests {
    private let handler = VideoResolutionMessageHandler()

    @Test("Should reach 4K only when data is neither expensive nor being saved", arguments: [
        (false, false, VideoResolution.ultraHD),
        (true, false, .fullHD),
        (false, true, .standard),
        (true, true, .standard)
    ])
    func connection(isExpensive: Bool, isConstrained: Bool, expected: VideoResolution) {
        #expect(VideoResolution(isExpensive: isExpensive, isConstrained: isConstrained) == expected)
    }

    @Test("YouTube should see a player as wide as the resolution", arguments: [
        CGSize(width: 400, height: 700), CGSize(width: 900, height: 300)
    ])
    func playerWidth(size: CGSize) async throws {
        handler.resolution = .ultraHD
        let page = await load("https://www.youtube.com/embed/a?controls=1", size: size)

        #expect(try await page.videoWidth(in: size) == 3840)
    }

    @Test("Should follow the connection when another video loads")
    func followsConnection() async throws {
        let size = CGSize(width: 400, height: 700)
        handler.resolution = .ultraHD
        let page = await load("https://www.youtube.com/embed/a", size: size)

        handler.resolution = .standard
        _ = try await page.callAsyncJavaScript("""
            await new Promise(function(resolve) {
              window.addEventListener('resize', resolve, { once: true });
              document.querySelector('video').dispatchEvent(new Event('loadstart'));
            });
            """, contentWorld: .page)

        #expect(try await page.videoWidth(in: size) == 854)
    }

    @Test("Should leave other sites and videos without controls alone", arguments: [
        "https://notyoutube.com/embed/a",
        "https://www.youtube.com/embed/a?autoplay=1&controls=0"
    ])
    func leavesOthersAlone(url: String) async throws {
        handler.resolution = .ultraHD
        let size = CGSize(width: 400, height: 700)
        let page = await load(url, size: size)

        #expect(try await page.videoWidth(in: size) < 3840)
    }

    private func load(_ url: String, size: CGSize) async -> WKWebView {
        let configuration = WKWebViewConfiguration()
        handler.install(on: configuration.userContentController)
        let page = WKWebView(frame: CGRect(origin: .zero, size: size), configuration: configuration)
        let html = "<meta name='viewport' content='width=device-width'><video></video>"
        await PageLoader().load(html, baseURL: URL(string: url), in: page)
        return page
    }
}

private extension WKWebView {
    func videoWidth(in size: CGSize) async throws -> Int {
        let ratio = try await callAsyncJavaScript("return window.devicePixelRatio", contentWorld: .page) as? Double
        return Int(((ratio ?? 0) * min(size.width, size.height * 16 / 9)).rounded())
    }
}

@MainActor
private final class PageLoader: NSObject, WKNavigationDelegate {
    private var continuation: CheckedContinuation<Void, Never>?

    func load(_ html: String, baseURL: URL?, in webView: WKWebView) async {
        webView.navigationDelegate = self
        await withCheckedContinuation { continuation in
            self.continuation = continuation
            webView.loadHTMLString(html, baseURL: baseURL)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation?) {
        continuation?.resume()
        continuation = nil
    }
}
