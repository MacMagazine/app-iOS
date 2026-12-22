import Testing
@testable import VideosLibrary
import WebKit

@Suite("Optional Captions")
@MainActor
struct OptionalCaptionsTests {
    @Test("Should install the script only once")
    func installsOnce() {
        let controller = WKUserContentController()

        #expect(OptionalCaptions.install(on: controller))
        #expect(!OptionalCaptions.install(on: controller))
        #expect(controller.userScripts.count == 1)
        #expect(controller.userScripts.first?.isForMainFrameOnly == false)
        #expect(controller.userScripts.first?.injectionTime == .atDocumentStart)
    }

    @Test("Should turn YouTube's forced track into subtitles that page scripts cannot turn on", arguments: [
        "https://www.youtube.com",
        "https://www.youtube-nocookie.com"
    ])
    func replacesForcedTrack(host: String) async throws {
        let result = try await run("""
            var t = document.querySelector('video').addTextTrack('forced');
            var before = t.mode;
            t.mode = 'showing';
            t.mode = 'hidden';
            var unchanged = t.mode === before;
            t.mode = 'disabled';
            t.addCue(new VTTCue(0, 1, 'a'));
            t.mode = 'disabled';
            return [t.kind, String(unchanged), t.mode, String(document.querySelectorAll('track').length)].join(',');
            """, host: host)

        #expect(result == "subtitles,true,disabled,1")
    }

    @Test("Should leave other tracks and other sites alone", arguments: [
        ("https://www.youtube.com", "subtitles"),
        ("https://notyoutube.com", "forced")
    ])
    func leavesTracksAlone(host: String, kind: String) async throws {
        let result = try await run("""
            var t = document.querySelector('video').addTextTrack('\(kind)');
            t.mode = 'showing';
            return [t.kind, t.mode].join(',');
            """, host: host)

        #expect(result == "\(kind),showing")
    }

    private func run(_ javaScript: String, host: String) async throws -> String? {
        let configuration = WKWebViewConfiguration()
        OptionalCaptions.install(on: configuration.userContentController)
        let webView = WKWebView(frame: .zero, configuration: configuration)
        await PageLoader().load("<video></video>", baseURL: URL(string: host), in: webView)

        return try await webView.callAsyncJavaScript(javaScript, contentWorld: .page) as? String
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
