import AVFoundation
import Combine
import FeedLibrary
import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
import MediaPlayer
import Observation
import SwiftData
import UIKit

@MainActor
@Observable
public class PodcastPlayerManager {
    var currentPodcast: PodcastDB?
    public internal(set) var isPlaying = false
    var isFullscreen = false
    var currentTime: TimeInterval = 0
    var duration: TimeInterval = 0
    var playbackRate: Float = 1.0
    var isScrubbing = false
    var chapters = [PodcastChapter]()

    /// Whether the mini player is on screen, playing or paused.
    public var hasPodcast: Bool { currentPodcast != nil }

    /// Returns the currently playing chapter based on currentTime
    var currentChapter: PodcastChapter? {
        chapters.first { chapter in
            currentTime >= chapter.start.seconds &&
            currentTime < chapter.end.seconds
        }
    }

    private var player: AVPlayer?
    private var timeObserver: Any?
    private var cancellables = Set<AnyCancellable>()
    private var playerStatus: AnyCancellable?
    private var isTerminationObserved = false
    private var seekInProgress: UUID?
    private var currentLoad = UUID()
    private let progress = PodcastProgressTracker()
    private var isAudioSessionSetup = false
    private var isRemoteControlsSetup = false

    private var cover: UIImage?

    private let notificationCenter: NotificationCenter
    private let downloadCover: () async -> UIImage?

    public convenience init() {
        self.init(notificationCenter: .default) {
            guard let url = URL(string: Constants.coverURL) else { return nil }
            return await ImagePreloader.image(at: url, side: 600)
        }
    }

    init(notificationCenter: NotificationCenter = .default, downloadCover: @escaping () async -> UIImage?) {
        self.notificationCenter = notificationCenter
        self.downloadCover = downloadCover
    }

    public func observeSessionState(_ sessionState: SessionState) {
        Task { @MainActor [weak self] in
            var wasPlaying = false
            while !Task.isCancelled {
                let isPlaying = withObservationTracking {
                    sessionState.isPlayingVideos
                } onChange: {}

                // Only when a video starts, so that a podcast played after it is not paused again.
                if isPlaying, !wasPlaying {
                    self?.pause()
                }
                wasPlaying = isPlaying

                try? await Task.sleep(for: .milliseconds(100))
            }
        }
    }
}

// MARK: - Public methods -

public extension PodcastPlayerManager {
    /// Plays an episode from where it was left, or toggles it when it is the current one.
    func loadPodcast(_ podcast: PodcastDB, using context: ModelContext?) {
        guard let url = URL(string: podcast.podcastURL) else { return }

        setupAudioSession()
        setupRemoteTransportControls()
        saveProgressOnTermination()

        if currentPodcast != nil, progress.isTracking(podcast) {
            togglePlayPause()
            return
        }

        saveProgress()
        cancellables.removeAll()
        let start = progress.begin(podcast, using: context)

        currentPodcast = podcast
        let load = UUID()
        currentLoad = load
        let playerItem = AVPlayerItem(url: url)

        if player == nil {
            player = AVPlayer(playerItem: playerItem)
        } else {
            player?.replaceCurrentItem(with: playerItem)
        }
        movePlayer(to: start)

        Task {
            chapters = await getChapter(using: url)
        }
        Task {
            await loadCover()
        }

        setupTimeObserver()
        setupPlayerStatusObserver()
        setupItemObservers(playerItem)

        NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: playerItem,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.currentLoad == load else { return }
                self.handlePlaybackEnd()
            }
        }

        play()
    }

    func play() {
        player?.play()
        player?.rate = playbackRate
        isPlaying = true
        updateNowPlayingInfo()
    }

    func pause() {
        player?.pause()
        isPlaying = false
        saveProgress()
        updateNowPlayingInfo()
    }

    func close() {
        pause()
        progress.end(length: duration)
        currentPodcast = nil
    }

    func saveProgress() {
        progress.save(length: duration)
    }

    func togglePlayPause() {
        if isPlaying {
            pause()
        } else {
            play()
        }
    }

    func seek(to time: TimeInterval) {
        movePlayer(to: time)
        progress.move(to: time)
        if !isPlaying {
            saveProgress()
        }
        updateNowPlayingInfo()
    }

    func skip(by seconds: Double) {
        let newTime = currentTime + seconds
        seek(to: max(0, min(newTime, duration)))
    }

    func setPlaybackRate(_ rate: Float) {
        playbackRate = rate
        if isPlaying {
            player?.rate = rate
        }
    }

    func toPreviousChapter() {
        if let currentChapter,
           let index = chapters.firstIndex(of: currentChapter),
           index > 0 {
            seek(to: chapters[index - 1].start.seconds)
        }
    }

    func toNextChapter() {
        if let currentChapter,
           let index = chapters.firstIndex(of: currentChapter),
           index < chapters.count - 1 {
            seek(to: chapters[index + 1].start.seconds)
        }
    }
}

// MARK: - Private methods -

private extension PodcastPlayerManager {
    func setupAudioSession() {
        guard !isAudioSessionSetup else { return }
        isAudioSessionSetup = true

        Task.detached {
            try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .spokenAudio)
            try? AVAudioSession.sharedInstance().setActive(true)
        }
    }

    func setupRemoteTransportControls() {
        guard !isRemoteControlsSetup else { return }
        isRemoteControlsSetup = true

        let commandCenter = MPRemoteCommandCenter.shared()

        commandCenter.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.play()
            }
            return .success
        }

        commandCenter.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.pause()
            }
            return .success
        }

        commandCenter.skipForwardCommand.preferredIntervals = [15]
        commandCenter.skipForwardCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.skip(by: 15)
            }
            return .success
        }

        commandCenter.skipBackwardCommand.preferredIntervals = [15]
        commandCenter.skipBackwardCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.skip(by: -15)
            }
            return .success
        }

        commandCenter.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            Task { @MainActor in
                self?.seek(to: event.positionTime)
            }
            return .success
        }
    }

    func setupTimeObserver() {
        guard let player = player else { return }
        let load = currentLoad

        if let timeObserver = timeObserver {
            player.removeTimeObserver(timeObserver)
        }

        let interval = CMTime(seconds: 0.5, preferredTimescale: CMTimeScale(NSEC_PER_SEC))
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            guard let self = self else { return }
            Task { @MainActor in
                guard self.currentLoad == load else { return }
                self.playbackAdvanced(to: time.seconds)
            }
        }
    }

    /// The system pauses the player by itself, such as when the headphones are disconnected
    /// or a call comes in.
    func setupPlayerStatusObserver() {
        guard playerStatus == nil else { return }

        playerStatus = player?.publisher(for: \.timeControlStatus)
            .sink { [weak self] status in
                guard status == .paused else { return }
                Task { @MainActor in
                    guard let self, self.isPlaying, self.player?.timeControlStatus == .paused else { return }
                    self.pause()
                }
            }
    }

    func saveProgressOnTermination() {
        guard !isTerminationObserved else { return }
        isTerminationObserved = true

        notificationCenter.addObserver(
            forName: UIApplication.willTerminateNotification,
            object: nil,
            queue: nil
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.saveProgress()
            }
        }
    }

    /// Until the player gets there, it still reports the time it is leaving.
    func movePlayer(to time: TimeInterval) {
        currentTime = time
        guard let player else { return }

        let seek = UUID()
        seekInProgress = seek
        player.seek(to: CMTime(seconds: time, preferredTimescale: CMTimeScale(NSEC_PER_SEC))) { [weak self] _ in
            Task { @MainActor in
                guard let self, self.seekInProgress == seek else { return }
                self.seekInProgress = nil
            }
        }
    }

    func setupItemObservers(_ item: AVPlayerItem) {
        item.publisher(for: \.duration)
            .sink { [weak self] duration in
                self?.duration = duration.seconds
            }
            .store(in: &cancellables)

        item.publisher(for: \.status)
            .sink { [weak self] status in
                if status == .readyToPlay {
                    Task { @MainActor in
                        self?.updateNowPlayingInfo()
                    }
                }
            }
            .store(in: &cancellables)
    }

    func updateNowPlayingInfo() {
        guard let nowPlayingInfo else { return }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nowPlayingInfo
    }
}

// MARK: - Lock screen and Control Center -

extension PodcastPlayerManager {
    var nowPlayingInfo: [String: Any]? {
        guard let currentPodcast else { return nil }

        let length: TimeInterval = duration.isFinite ? duration : 0
        let rate: Float = isPlaying ? playbackRate : 0
        var info: [String: Any] = [
            MPMediaItemPropertyTitle: currentPodcast.title,
            MPMediaItemPropertyArtist: "MacMagazine",
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPMediaItemPropertyPlaybackDuration: length,
            MPNowPlayingInfoPropertyPlaybackRate: rate
        ]
        if let cover {
            info[MPMediaItemPropertyArtwork] = Self.artwork(cover)
        }
        return info
    }

    /// Without a connection there is no cover, and the next episode tries again.
    func loadCover() async {
        guard cover == nil, let image = await downloadCover() else { return }
        cover = image
        updateNowPlayingInfo()
    }

    /// The system asks for the image outside the main thread, so this can't belong to the main actor.
    nonisolated static func artwork(_ image: UIImage) -> MPMediaItemArtwork {
        MPMediaItemArtwork(boundsSize: image.size) { _ in image }
    }
}

// MARK: - Playback events -

extension PodcastPlayerManager {
    func playbackAdvanced(to time: TimeInterval) {
        guard !isScrubbing, seekInProgress == nil else { return }
        currentTime = time
        if isPlaying {
            progress.advance(to: time)
        }
    }

    func handlePlaybackEnd() {
        isPlaying = false
        progress.finish(length: duration)
        movePlayer(to: 0)
        updateNowPlayingInfo()
    }
}

// MARK: - Chapter methods -

extension PodcastPlayerManager {
    func getChapter(using url: URL) async -> [PodcastChapter] {
        var response = [PodcastChapter]()
        let asset = AVURLAsset(url: url)
        let locales = (try? await asset.load(.availableChapterLocales)) ?? []

        for locale in locales {
            let chapters = (try? await asset.loadChapterMetadataGroups(
                withTitleLocale: locale,
                containingItemsWithCommonKeys: [AVMetadataKey.commonKeyArtwork]
            )) ?? []

            for chapter in chapters {
                let timeRange = chapter.timeRange

                let titleItem = AVMetadataItem.metadataItems(
                    from: chapter.items,
                    withKey: AVMetadataKey.commonKeyTitle,
                    keySpace: .common
                ).first
                let title: String = (try? await titleItem?.load(.stringValue)) ?? ""

                let artworkItem = AVMetadataItem.metadataItems(
                    from: chapter.items,
                    withKey: AVMetadataKey.commonKeyArtwork,
                    keySpace: .common
                ).first
                let artworkData = try? await artworkItem?.load(.dataValue)

                response.append(
                    PodcastChapter(
                        title: title,
                        start: timeRange.start,
                        end: timeRange.end,
                        duration: timeRange.duration,
                        artworkData: artworkData
                    )
                )
            }
        }
        return response.sorted
    }
}

// MARK: - Array Extension -

extension Array where Element == PodcastChapter {
    var sorted: Self {
        self.sorted(by: { $0.start.seconds < $1.start.seconds })
    }
}
