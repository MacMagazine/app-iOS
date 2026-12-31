import MacMagazineLibrary
import MacMagazineUILibrary
import UIKit
import WebKit

/// The YouTube player, in a page of our own that talks to its official JavaScript API.
@MainActor
final class YouTubePage: NSObject, VideoPlayerPage {
    static let handlerName = "videoPlayer"

    let webView: WKWebView
    var onEvent: ((VideoPlayerEvent) -> Void)?

    private var openings = 0

    override init() {
        let configuration = WKWebViewConfiguration()
        configuration.allowsAirPlayForMediaPlayback = true
        configuration.allowsPictureInPictureMediaPlayback = true
        // Videos always open in the player of the system.
        configuration.allowsInlineMediaPlayback = false
        // The tap is on a card of the app, which the page knows nothing about.
        configuration.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(frame: .zero, configuration: configuration)
        super.init()

        let controller = configuration.userContentController
        controller.add(self, name: Self.handlerName)
        controller.addUserScript(MMWebViewUserScripts.optionalYouTubeCaptions)
        controller.addUserScript(MMWebViewUserScripts.unfreezeYouTube)
        controller.addUserScript(Self.presentationObserver)
        VideoResolutionMessageHandler.shared.install(on: controller)
        #if targetEnvironment(simulator)
        controller.addUserScript(MMWebViewUserScripts.hideUnplayableCodecs)
        #endif

        if ProcessInfo.processInfo.isiOSAppOnMac {
            // Otherwise, videos on a Mac are limited to 360p.
            webView.customUserAgent = Utils.safariUserAgent
        }
        webView.navigationDelegate = self
        webView.scrollView.isScrollEnabled = false
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
    }

    func load() {
        let origin = "https://\(Bundle.main.bundleIdentifier ?? "com.brit.macmagazine")"
        webView.loadHTMLString(Self.html(origin: origin), baseURL: URL(string: origin))
    }

    func open(_ videoID: String, at time: Double) async -> VideoPosition? {
        openings += 1
        return await call("return openVideo(id, time);", arguments: ["id": videoID, "time": time])
    }

    /// The video leaves the page last: the player of the system stays open, all black, if it loses its video first.
    /// On a Mac, `closeAllMediaPresentations()` doesn't close it, so the video itself is asked to.
    func stop() async -> VideoPosition? {
        let opening = openings
        let position = await call("return position();")
        await webView.pauseAllMediaPlayback()
        _ = await call("await closePlayer();")
        if opening == openings {
            _ = await call("player.stopVideo();")
        }
        return position
    }
}

private extension YouTubePage {
    func call(_ javaScript: String, arguments: [String: Any] = [:]) async -> VideoPosition? {
        let result = try? await webView.callAsyncJavaScript(javaScript, arguments: arguments, contentWorld: .page)
        return VideoPosition(result)
    }
}

extension VideoPosition {
    init?(_ message: Any?) {
        guard let message = message as? [String: Any],
              let videoID = message["id"] as? String,
              let time = message["time"] as? Double,
              let duration = message["duration"] as? Double else { return nil }
        self.init(videoID: videoID, time: time, duration: duration)
    }
}

extension VideoPlayerEvent {
    init?(_ message: Any) {
        guard let body = message as? [String: Any], let name = body["event"] as? String else { return nil }
        let position = VideoPosition(body)
        switch (name, position) {
        case ("ready", _): self = .ready
        case ("unavailable", _): self = .unavailable
        case ("playing", _): self = .playing
        case let ("paused", position?): self = .paused(position)
        case let ("ended", position?): self = .ended(position)
        case let ("progress", position?): self = .progress(position)
        case ("failed", _): self = .failed
        case ("presented", _): self = .presented
        case ("floating", _): self = .floating
        case ("dismissed", _): self = .dismissed
        default: return nil
        }
    }
}

// MARK: - Messages from the page -

extension YouTubePage: WKScriptMessageHandler {
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let event = VideoPlayerEvent(message.body) else { return }
        onEvent?(event)
    }
}

extension YouTubePage: WKNavigationDelegate {
    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        onEvent?(.unavailable)
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation?, withError error: any Error) {
        onEvent?(.unavailable)
    }
}

// MARK: - Page -

extension YouTubePage {
    /// YouTube's API doesn't tell when the player of the system opens and closes, nor where a paused video
    /// was moved to, but the video itself does. It is also the one that can close that player.
    static var presentationObserver: WKUserScript {
        WKUserScript(
            source: """
                (function() {
                  if (!/(^|\\.)youtube(-nocookie)?\\.com$/.test(location.hostname)) return;
                  function report(event) {
                    var video = event.target;
                    if (!isFinite(video.duration)) return;
                    window.parent.postMessage({ mmTime: video.currentTime, mmDuration: video.duration }, '*');
                  }
                  document.addEventListener('seeked', report, true);
                  document.addEventListener('webkitpresentationmodechanged', function(event) {
                    report(event);
                    var names = { 'inline': 'dismissed', 'picture-in-picture': 'floating' };
                    var name = names[event.target.webkitPresentationMode] || 'presented';
                    window.webkit.messageHandlers.\(handlerName).postMessage({ event: name });
                    if (name === 'dismissed') window.parent.postMessage({ mmClosed: true }, '*');
                  }, true);
                  window.addEventListener('message', function(event) {
                    if (event.source !== window.parent || event.data !== 'mmClose') return;
                    var open = Array.from(document.querySelectorAll('video')).filter(function(video) {
                      return video.webkitPresentationMode && video.webkitPresentationMode !== 'inline';
                    });
                    if (!open.length) window.parent.postMessage({ mmClosed: true }, '*');
                    open.forEach(function(video) { video.webkitSetPresentationMode('inline'); });
                  });
                })();
                """,
            injectionTime: .atDocumentStart,
            forMainFrameOnly: false
        )
    }

    static func html(origin: String) -> String {
        """
        <!DOCTYPE html><html><head>
        <meta name="viewport" content="width=device-width, initial-scale=1">
        <style>
        html, body { margin: 0; height: 100%; overflow: hidden; background: #000; }
        #player { display: block; width: 100%; height: 100%; border: 0; }
        </style>
        </head><body>
        <div id="player"></div>
        <script>
        var player;
        var reported = null;
        var playerIsClosed = function() {};

        window.addEventListener('message', function(event) {
          if (event.origin !== 'https://www.youtube.com' || !event.data) return;
          if (event.data.mmClosed) playerIsClosed();
          if (event.data.mmTime === undefined) return;
          reported = { time: event.data.mmTime, duration: event.data.mmDuration };
        });

        // The API only updates the time while the video plays.
        function position() {
          var id = new URL(player.getVideoUrl()).searchParams.get('v');
          if (reported && player.getPlayerState() !== 1) return Object.assign({ id: id }, reported);
          return { id: id, time: player.getCurrentTime(), duration: player.getDuration() };
        }

        function send(event) {
          var message = { event: event };
          try { Object.assign(message, position()); } catch (error) {}
          window.webkit.messageHandlers.\(handlerName).postMessage(message);
        }

        function openVideo(id, time) {
          var previous = null;
          try { previous = position(); } catch (error) {}
          reported = null;
          player.loadVideoById(id, time);
          return previous;
        }

        function closePlayer() {
          var frame = document.querySelector('iframe');
          if (!frame) return Promise.resolve();
          return new Promise(function(resolve) {
            playerIsClosed = resolve;
            setTimeout(resolve, 1000);
            frame.contentWindow.postMessage('mmClose', 'https://www.youtube.com');
          });
        }

        function onYouTubeIframeAPIReady() {
          player = new YT.Player('player', {
            width: '100%',
            height: '100%',
            videoId: '',
            playerVars: {
              playsinline: 1, controls: 1, fs: 0, enablejsapi: 1, autoplay: 1, hl: 'pt-BR',
              origin: '\(origin)', widget_referrer: '\(origin)'
            },
            events: {
              onReady: function() { send('ready'); },
              onError: function() { send('failed'); },
              onStateChange: function(event) {
                var names = { 0: 'ended', 1: 'playing', 2: 'paused' };
                if (event.data === 1) reported = null;
                if (names[event.data]) send(names[event.data]);
              }
            }
          });
        }

        setInterval(function() {
          if (player && player.getPlayerState && player.getPlayerState() === 1) send('progress');
        }, 30000);
        </script>
        <script src="https://www.youtube.com/iframe_api" onerror="send('unavailable')"></script>
        </body></html>
        """
    }
}
