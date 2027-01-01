import Foundation
import MacMagazineUILibrary
import Testing
@testable import VideosLibrary
import WebKit

@Suite("YouTube Page")
@MainActor
struct YouTubePageTests {
    @Test("Should read the messages of the page")
    func messages() {
        let body: [String: Any] = ["id": "a", "time": 12.5, "duration": 100.0]
        let position = VideoPosition(videoID: "a", time: 12.5, duration: 100)
        func event(_ name: String) -> VideoPlayerEvent? {
            VideoPlayerEvent(body.merging(["event": name]) { $1 })
        }

        #expect(event("paused") == .paused(position))
        #expect(event("ended") == .ended(position))
        #expect(event("progress") == .progress(position))
        #expect(event("playing") == .playing)
        #expect(event("other") == nil)
        #expect(VideoPlayerEvent(["event": "ready"]) == .ready)
        #expect(VideoPlayerEvent(["event": "presented"]) == .presented)
        #expect(VideoPlayerEvent(["event": "floating"]) == .floating)
        #expect(VideoPlayerEvent(["event": "dismissed"]) == .dismissed)
        #expect(VideoPlayerEvent(["event": "paused"]) == nil)
        #expect(VideoPlayerEvent("ready") == nil)
    }

    @Test("Should install the scripts that fix YouTube's player, in every frame")
    func scripts() {
        let scripts = YouTubePage().webView.configuration.userContentController.userScripts

        for script in [
            MMWebViewUserScripts.optionalYouTubeCaptions,
            MMWebViewUserScripts.unfreezeYouTube,
            YouTubePage.presentationObserver
        ] {
            #expect(scripts.count { $0.source == script.source } == 1)
        }
        #expect(scripts.allSatisfy { !$0.isForMainFrameOnly && $0.injectionTime == .atDocumentStart })
    }

    /// Same page, with a fake player in place of the one that comes from YouTube.
    private func load(_ page: YouTubePage) async {
        let html = YouTubePage.html(origin: "https://example.com").replacing(
            "<script src=\"https://www.youtube.com/iframe_api\" onerror=\"send('unavailable')\"></script>",
            with: """
                <script>
                var calls = [];
                window.YT = { Player: function(element, options) {
                  this.id = null; this.time = 0; this.state = 2;
                  this.getPlayerState = function() { return this.state; };
                  this.getVideoUrl = function() { return 'https://www.youtube.com/watch?t=1' + (this.id ? '&v=' + this.id : ''); };
                  this.getCurrentTime = function() { return this.time; };
                  this.getDuration = function() { return 100; };
                  this.loadVideoById = function(id, time) { this.id = id; this.time = time; calls.push(id); };
                  this.stopVideo = function() { calls.push('stop'); };
                  this.options = options;
                } };
                onYouTubeIframeAPIReady();
                player.options.events.onReady();
                </script>
                """
        )
        let loader = PageLoader()
        await loader.load(html, baseURL: URL(string: "https://example.com"), in: page.webView)
    }

    private func run(_ script: String, in page: YouTubePage) async throws {
        _ = try await page.webView.callAsyncJavaScript(script, contentWorld: .page)
    }

    @Test("Should use the time reported by the video itself while it is paused")
    func reportedTime() async throws {
        let page = YouTubePage()
        await load(page)
        _ = await page.open("a", at: 10)
        func report(_ time: Int, origin: String) -> String {
            "window.dispatchEvent(new MessageEvent('message', { origin: '\(origin)', data: { mmTime: \(time), mmDuration: 101 } }));"
        }

        try await run(report(50, origin: "https://example.org"), in: page)
        #expect(await page.stop() == VideoPosition(videoID: "a", time: 10, duration: 100))

        try await run(report(60, origin: "https://www.youtube.com"), in: page)
        #expect(await page.stop() == VideoPosition(videoID: "a", time: 60, duration: 101))

        try await run("player.state = 1;", in: page)
        #expect(await page.stop() == VideoPosition(videoID: "a", time: 10, duration: 100))

        try await run("player.options.events.onStateChange({ data: 1 }); player.state = 2;", in: page)
        #expect(await page.stop() == VideoPosition(videoID: "a", time: 10, duration: 100))
    }

    @Test("Should only take the video from the page after the player of the system has closed")
    func stopOrder() async throws {
        let page = YouTubePage()
        await load(page)
        _ = await page.open("a", at: 0)
        try await run("""
            closePlayer = function() {
              return new Promise(function(resolve) {
                setTimeout(function() { calls.push('closed'); resolve(); }, 50);
              });
            };
            """, in: page)

        _ = await page.stop()

        let calls = try await page.webView.callAsyncJavaScript("return calls.join();", contentWorld: .page) as? String
        #expect(calls == "a,closed,stop")
    }

    @Test("Should leave alone a video opened while the previous one closes")
    func openWhileStopping() async throws {
        let page = YouTubePage()
        await load(page)
        _ = await page.open("a", at: 0)
        try await run("""
            closing = new Promise(function(resolve) { isClosing = resolve; });
            closed = new Promise(function(resolve) { finishClosing = resolve; });
            closePlayer = function() { isClosing(); return closed; };
            """, in: page)

        async let stopped = page.stop()
        try await run("await closing;", in: page)
        _ = await page.open("b", at: 0)
        try await run("finishClosing();", in: page)
        _ = await stopped

        let calls = try await page.webView.callAsyncJavaScript("return calls.join();", contentWorld: .page) as? String
        #expect(calls == "a,b")
    }

    @Test("Should open and stop videos with the API of YouTube, and tell where they were")
    func commands() async throws {
        let page = YouTubePage()
        var events: [VideoPlayerEvent] = []
        page.onEvent = { events.append($0) }
        await load(page)

        #expect(await page.open("a", at: 12.5) == nil)
        #expect(await page.open("b", at: 3) == VideoPosition(videoID: "a", time: 12.5, duration: 100))
        #expect(await page.stop() == VideoPosition(videoID: "b", time: 3, duration: 100))
        let calls = try await page.webView.callAsyncJavaScript("return calls.join();", contentWorld: .page) as? String
        #expect(calls == "a,b,stop")

        _ = try await page.webView.callAsyncJavaScript("""
            [3, 1, 2, 0].forEach(function(state) { player.options.events.onStateChange({ data: state }); });
            player.options.events.onError();
            """, contentWorld: .page)
        let position = VideoPosition(videoID: "b", time: 3, duration: 100)
        #expect(events == [.ready, .playing, .paused(position), .ended(position), .failed])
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
