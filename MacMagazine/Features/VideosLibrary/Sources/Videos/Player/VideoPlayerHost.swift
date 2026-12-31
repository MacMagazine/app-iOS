import MacMagazineLibrary
import SwiftUI
import WebKit

public extension View {
    /// Apply once, to the root view. The page stays there, out of sight, no matter which screen opens a video.
    func videoPlayer(_ player: VideoPlayer) -> some View {
        modifier(VideoPlayerHost(player: player))
    }
}

private struct VideoPlayerHost: ViewModifier {
    @Environment(SessionState.self) private var sessionState

    let player: VideoPlayer

    func body(content: Content) -> some View {
        content
            .background {
                if let page = player.page as? YouTubePage {
                    YouTubePageView(webView: page.webView)
                        .ignoresSafeArea()
                        .opacity(0)
                        .accessibilityHidden(true)
                }
            }
            .onChange(of: player.isPlaying) { _, isPlaying in
                sessionState.isPlayingVideos = isPlaying
            }
            .onChange(of: sessionState.isPlayingPodcasts) { _, isPlaying in
                if isPlaying {
                    player.stop()
                }
            }
    }
}

private struct YouTubePageView: UIViewRepresentable {
    let webView: WKWebView

    func makeUIView(context: Context) -> WKWebView { webView }

    func updateUIView(_ uiView: WKWebView, context: Context) {}
}
