import Foundation

@MainActor
protocol VideoPlayerPage: AnyObject {
    var isOnScreen: Bool { get }
    /// YouTube's player state, or `nil` while the page cannot receive videos.
    func playerState() async -> Int?
    func cue(_ videoId: String, time: Double)
    /// Makes the next video sent to the player ignore its position, if it is this one.
    func startNextCueFromBeginning(of videoId: String)
    func reloadPage()
}

/// The package sends each video to the player only once and ignores failures, so a tap made before the
/// player is ready is lost, and so is every new tap on that video. This follows each tap until the video
/// plays, sending it again when the package's attempt could not work.
@MainActor
final class VideoOpener {
    struct Request: Equatable {
        let videoId: String
        /// Position the package sends to the player.
        let time: Double
        var isFinished = false

        var startTime: Double { isFinished ? 0 : time }
    }

    private enum Limit {
        static let polling = Duration.milliseconds(100)
        static let pageLoad = Duration.seconds(10)
        static let opening = Duration.seconds(10)
    }

    private static let playing = 1

    private let now: () -> ContinuousClock.Instant
    private let sleep: (Duration) async throws -> Void

    private weak var page: (any VideoPlayerPage)?
    private var pageLoadedAt: ContinuousClock.Instant
    private var opening: Request?
    private var lastRequest: Request?
    private var task: Task<Void, Never>?

    init(
        now: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now },
        sleep: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.now = now
        self.sleep = sleep
        pageLoadedAt = now()
    }

    func attach(_ page: any VideoPlayerPage) {
        guard self.page !== page else { return }
        self.page = page
        pageLoadedAt = now()
        lastRequest = opening
    }

    /// - Parameters:
    ///   - onCue: Called when the video is sent again to the player.
    ///   - onFailure: Called when the video did not start, so that it can be selected again.
    /// - Returns: The task following the video, or `nil` when there is nothing to follow.
    @discardableResult
    func open(
        _ request: Request,
        onCue: @escaping () -> Void,
        onFailure: @escaping () -> Void
    ) -> Task<Void, Never>? {
        guard request != opening else { return nil }

        // The package ignores a request equal to the previous one.
        let isIgnoredByPackage = request == lastRequest
        lastRequest = request
        // A tap can arrive before the player joins the screen, but a hidden tab must not open the video.
        guard page?.isOnScreen ?? true else { return nil }

        task?.cancel()
        opening = request
        if request.isFinished {
            page?.startNextCueFromBeginning(of: request.videoId)
        }
        // Checks the player before the package sends the video: if it is ready here, it is ready there.
        let task = Task.immediate {
            let didStart = await follow(request, needsCue: isIgnoredByPackage, onCue: onCue)
            guard !Task.isCancelled else { return }
            opening = nil
            if !didStart {
                onFailure()
            }
        }
        self.task = task
        return task
    }
}

private extension VideoOpener {
    func follow(
        _ request: Request,
        needsCue isIgnoredByPackage: Bool,
        onCue: () -> Void
    ) async -> Bool {
        let deadline = now() + Limit.opening
        var needsCue = isIgnoredByPackage

        while now() < deadline {
            let state = await page?.playerState()
            guard !Task.isCancelled else { return false }

            if state == nil {
                needsCue = true
                reloadIfStuck()
            } else if needsCue {
                guard let page, page.isOnScreen else { return false }
                needsCue = false
                onCue()
                page.cue(request.videoId, time: request.startTime)
            } else if state == Self.playing {
                return true
            }

            guard (try? await sleep(Limit.polling)) != nil else { return false }
        }
        return false
    }

    /// Without a connection, or after iOS ends the page's process, the page never becomes ready by itself.
    func reloadIfStuck() {
        guard let page, now() - pageLoadedAt > Limit.pageLoad else { return }
        pageLoadedAt = now()
        page.reloadPage()
    }
}
