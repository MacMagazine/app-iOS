import Foundation

/// How far a video went, according to YouTube.
struct VideoPosition: Equatable, Sendable {
    let videoID: String
    /// Both in seconds.
    let time: Double
    let duration: Double
}

enum VideoPlayerEvent: Equatable, Sendable {
    /// The page can receive videos.
    case ready
    /// The page did not load, or iOS ended its process.
    case unavailable
    case playing
    case paused(VideoPosition)
    case ended(VideoPosition)
    case progress(VideoPosition)
    /// YouTube refused the video.
    case failed
    /// The video fills the screen.
    case presented
    /// The video is in picture in picture.
    case floating
    case dismissed
}

/// The web page that plays the videos.
@MainActor
protocol VideoPlayerPage: AnyObject {
    var onEvent: ((VideoPlayerEvent) -> Void)? { get set }

    func load()
    /// Replaces the current video and returns where it was.
    func open(_ videoID: String, at time: Double) async -> VideoPosition?
    /// Stops the current video, closes its screen and returns where it was.
    func stop() async -> VideoPosition?
}
