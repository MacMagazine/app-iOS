import Foundation
import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import StorageLibrary
import SwiftData

/// Plays the videos of the whole app, one at a time.
@MainActor
@Observable
public final class VideoPlayer {
    enum Limit {
        static let opening = Duration.seconds(20)
        static let retry = Duration.seconds(1)
        /// Changing the position also pauses the video, and going from full screen to picture in picture
        /// also dismisses it, both just for a moment.
        static let settling = Duration.milliseconds(500)
        static let durationTolerance = 5.0
    }

    /// The video that is open, even if paused.
    public private(set) var video: Video?
    /// Also true while the video opens, so that podcasts stop at once.
    public private(set) var isPlaying = false

    /// Created when the first list of videos appears.
    private(set) var page: (any VideoPlayerPage)?

    @ObservationIgnored private var isPageReady = false
    @ObservationIgnored private var hasStarted = false
    @ObservationIgnored private var hasAppeared = false
    @ObservationIgnored private var isFloating = false
    @ObservationIgnored private var pendingTime: Double?
    @ObservationIgnored private var screen = AnalyticsConstants.Screen.videos
    @ObservationIgnored private var openingTimeout: Task<Void, Never>?
    @ObservationIgnored private var pausing: Task<Void, Never>?
    @ObservationIgnored private var dismissal: Task<Void, Never>?

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let analytics: AnalyticsManager?
    @ObservationIgnored private let makePage: () -> any VideoPlayerPage
    @ObservationIgnored private let sleep: (Duration) async throws -> Void

    public convenience init(storage: Database, analytics: AnalyticsManager?) {
        self.init(
            context: storage.sharedModelContainer.mainContext,
            analytics: analytics,
            makePage: { YouTubePage() }
        )
    }

    init(
        context: ModelContext,
        analytics: AnalyticsManager? = nil,
        makePage: @escaping () -> any VideoPlayerPage,
        sleep: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.context = context
        self.analytics = analytics
        self.makePage = makePage
        self.sleep = sleep
    }
}

// MARK: - Commands -

public extension VideoPlayer {
    /// Loads the page in advance, so that the first video opens faster.
    func prepare() {
        guard page == nil else { return }
        let page = makePage()
        page.onEvent = { [weak self] in self?.handle($0) }
        self.page = page
        page.load()
    }

    /// Opens a video from where it stopped, or from the beginning if it had finished.
    func play(_ video: Video, from screen: AnalyticsConstants.Screen) {
        guard video.id != self.video?.id || openingTimeout == nil else { return }

        cancelTasks()
        let previous = hasStarted ? self.video : nil
        self.video = video
        self.screen = screen
        isPlaying = true
        hasStarted = false
        hasAppeared = false
        isFloating = false
        track(.videoStarted(id: video.id))
        giveUpLater()

        let time = startTime(of: video)
        if isPageReady {
            open(video, at: time, after: previous)
        } else {
            pendingTime = time
            reloadPage()
        }
    }

    /// Makes way for another screen of the app. In picture in picture, the video is not in its way.
    func uncoverApp() {
        guard !isFloating else { return }
        stop()
    }

    func stop() {
        guard let video else { return }
        let hadStarted = hasStarted
        cancelTasks()
        self.video = nil
        isPlaying = false
        hasStarted = false
        isFloating = false
        pendingTime = nil
        track(.videoStopped)

        guard isPageReady, let page else { return }
        Task {
            let position = await page.stop()
            if hadStarted {
                save(position, of: video)
            }
        }
    }
}

// MARK: - Events of the page -

private extension VideoPlayer {
    func handle(_ event: VideoPlayerEvent) {
        switch event {
        case .ready: pageIsReady()
        case .unavailable: pageIsUnavailable()
        case .failed: stop()
        case .playing: videoIsPlaying()
        case let .paused(position): videoIsPaused(at: position)
        case let .ended(position):
            save(position, of: video)
            isPlaying = false
        case let .progress(position): save(position, of: video)
        case .presented: videoIsPresented(floating: false)
        case .floating: videoIsPresented(floating: true)
        case .dismissed: videoIsDismissed()
        }
    }

    func pageIsReady() {
        isPageReady = true
        guard let video, let time = pendingTime else { return }
        pendingTime = nil
        open(video, at: time, after: nil)
    }

    func pageIsUnavailable() {
        isPageReady = false
        guard openingTimeout != nil, let video else { return stop() }
        pendingTime = pendingTime ?? startTime(of: video)
        Task {
            try? await sleep(Limit.retry)
            guard pendingTime != nil, !isPageReady else { return }
            page?.load()
        }
    }

    func videoIsPlaying() {
        guard video != nil else { return }
        pausing?.cancel()
        finishOpening()
        hasStarted = true
        isPlaying = true
    }

    func videoIsPaused(at position: VideoPosition) {
        guard hasStarted else { return }
        save(position, of: video)
        pausing?.cancel()
        pausing = afterSettling { $0.isPlaying = false }
    }

    func videoIsPresented(floating: Bool) {
        dismissal?.cancel()
        hasAppeared = true
        isFloating = floating
        // An ad can come first, and it may take longer than a video is given to open.
        finishOpening()
    }

    func videoIsDismissed() {
        // Opening a video closes the picture in picture of the previous one.
        guard video != nil, hasAppeared || hasStarted else { return }
        dismissal?.cancel()
        dismissal = afterSettling { $0.stop() }
    }
}

// MARK: - Opening -

private extension VideoPlayer {
    func open(_ video: Video, at time: Double, after previous: Video?) {
        guard let page else { return }
        Task {
            let position = await page.open(video.id, at: time)
            save(position, of: previous)
        }
    }

    /// A page that is still loading is loaded again, since it may be stuck without a connection.
    func reloadPage() {
        guard let page else { return prepare() }
        page.load()
    }

    func finishOpening() {
        openingTimeout?.cancel()
        openingTimeout = nil
    }

    func giveUpLater() {
        openingTimeout = Task { [weak self, sleep] in
            guard (try? await sleep(Limit.opening)) != nil, !Task.isCancelled else { return }
            self?.stop()
        }
    }

    func afterSettling(_ action: @escaping (VideoPlayer) -> Void) -> Task<Void, Never> {
        Task { [weak self, sleep] in
            guard (try? await sleep(Limit.settling)) != nil, !Task.isCancelled, let self else { return }
            action(self)
        }
    }

    func cancelTasks() {
        finishOpening()
        pausing?.cancel()
        dismissal?.cancel()
    }
}

// MARK: - Position -

private extension VideoPlayer {
    func startTime(of video: Video) -> Double {
        guard let record = SavedVideos(context: context).record(of: video.id),
              video.playbackProgress(in: record)?.isFinished != true else { return 0 }
        return record.current
    }

    /// The position can still be the one of the previous video, or the one of an ad.
    func save(_ position: VideoPosition?, of video: Video?) {
        guard let position, let video, position.videoID == video.id, position.time > 0 else { return }
        if let length = PlaybackProgress.length(of: video.duration),
           abs(position.duration - length) > Limit.durationTolerance { return }
        SavedVideos(context: context).save(position: position.time, of: video)
    }

    func track(_ button: AnalyticsConstants.ButtonID) {
        analytics?.track(.buttonTap(buttonId: button.id, screen: screen.name))
    }
}
