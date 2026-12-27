import SwiftUI
import WebKit
import YouTubeLibrary

public extension View {
    /// Apply to views that contain the YouTube player, so that every tap on a video opens it.
    func reliableVideoOpening(api: YouTubeAPI) -> some View {
        modifier(VideoOpeningModifier(api: api))
    }
}

private struct VideoOpeningModifier: ViewModifier {
    let api: YouTubeAPI

    @State private var opener = VideoOpener()

    func body(content: Content) -> some View {
        content
            .background(YouTubePlayerProbe { probe in
                guard let player = probe.nearestYouTubePlayer else { return }
                opener.attach(player)
            }.accessibilityHidden(true))
            .onChange(of: api.selectedVideo) { _, video in
                guard let video else { return }
                open(video)
            }
    }

    private func open(_ video: VideoDB) {
        let videoId = video.videoId
        opener.open(
            VideoOpener.Request(
                videoId: videoId,
                time: video.current,
                isFinished: video.playbackProgress?.isFinished == true
            ),
            onCue: {
                // The package clears the selection whenever it finishes fetching the list.
                if api.selectedVideo == nil {
                    api.selectedVideo = video
                }
            },
            onFailure: {
                if api.selectedVideo?.videoId == videoId {
                    api.selectedVideo = nil
                }
            }
        )
    }
}

// MARK: - Player -

extension YouTubePlayer: VideoPlayerPage {
    var isOnScreen: Bool { window != nil }

    func playerState() async -> Int? {
        await withCheckedContinuation { continuation in
            evaluateJavaScript("""
                typeof player === 'object' && player && typeof player.cueVideoById === 'function'
                  ? player.getPlayerState() : null
                """) { result, _ in
                continuation.resume(returning: result as? Int)
            }
        }
    }

    /// The page gets this before the package's own call, which is only made when the player view updates.
    func startNextCueFromBeginning(of videoId: String) {
        evaluateJavaScript("""
            if (typeof player === 'object' && player && typeof player.cueVideoById === 'function') {
              const cue = player.cueVideoById;
              player.cueVideoById = (id, time) => {
                player.cueVideoById = cue;
                return cue.call(player, id, id === '\(videoId)' ? 0 : time);
              };
            }
            """) { _, _ in }
    }

    func reloadPage() {
        load("", language: VideosViewModel.language)
    }
}
