import Foundation
import SwiftData
import Testing
@testable import VideosLibrary

@Suite("Video Player")
@MainActor
struct VideoPlayerTests {
    private final class PageMock: VideoPlayerPage {
        var onEvent: ((VideoPlayerEvent) -> Void)?
        var position: VideoPosition?
        private(set) var loads = 0
        private(set) var stops = 0
        private(set) var opened: [String] = []

        func load() { loads += 1 }
        func open(_ videoID: String, at time: Double) -> VideoPosition? {
            opened.append("\(videoID)@\(time)")
            return position
        }
        func stop() -> VideoPosition? {
            stops += 1
            return position
        }
    }

    /// Waits only end when the test says so.
    @MainActor
    private final class Clock {
        private var waits: [(Duration, CheckedContinuation<Void, Never>)] = []

        func sleep(_ duration: Duration) async throws {
            await withCheckedContinuation { waits.append((duration, $0)) }
            try Task.checkCancellation()
        }

        func finish(_ duration: Duration) async {
            await settle()
            waits.filter { $0.0 == duration }.forEach { $0.1.resume() }
            waits.removeAll { $0.0 == duration }
            await settle()
        }

        isolated deinit { waits.forEach { $0.1.resume() } }
    }

    private let page = PageMock()
    private let clock = Clock()
    private let context = makeContext()
    private let sut: VideoPlayer
    private let video = makeVideo(id: "a", duration: "01:40")

    init() {
        let page = page, clock = clock
        sut = VideoPlayer(context: context, makePage: { page }, sleep: { try await clock.sleep($0) })
    }

    private func save(_ position: Double, of video: Video) {
        SavedVideos(context: context).save(position: position, of: video)
    }

    private func savedPosition(of video: Video) -> Double? {
        SavedVideos(context: context).record(of: video.id)?.current
    }

    private func position(_ time: Double, of id: String = "a", duration: Double = 100) -> VideoPosition {
        VideoPosition(videoID: id, time: time, duration: duration)
    }

    private func startPlaying() async {
        sut.prepare()
        page.onEvent?(.ready)
        sut.play(video, from: .videos)
        await settle()
        page.onEvent?(.presented)
        page.onEvent?(.playing)
    }

    // MARK: - Opening

    @Test("Should load the page only once")
    func prepare() {
        sut.prepare()
        sut.prepare()

        #expect(page.loads == 1)
    }

    @Test("Should open right away when the page is ready, and count as playing since the tap")
    func open() async {
        sut.prepare()
        page.onEvent?(.ready)

        sut.play(video, from: .videos)
        #expect(sut.isPlaying)
        await settle()

        #expect(page.opened == ["a@0.0"])
        #expect(sut.video == video)
    }

    @Test("Should keep a tap made before the page is ready")
    func tapBeforeReady() async {
        sut.play(video, from: .videos)
        await settle()
        #expect(page.opened.isEmpty)

        page.onEvent?(.ready)
        await settle()

        #expect(page.opened == ["a@0.0"])
    }

    @Test("Should open only the last video tapped while the page loads")
    func lastTapWins() async {
        sut.play(video, from: .videos)
        sut.play(makeVideo(id: "b"), from: .search)
        page.onEvent?(.ready)
        await settle()

        #expect(page.opened == ["b@0.0"])
    }

    @Test("Should ignore a second tap on a video that is already opening, and accept it later")
    func repeatedTap() async {
        sut.prepare()
        page.onEvent?(.ready)
        sut.play(video, from: .videos)
        sut.play(video, from: .videos)
        await settle()
        #expect(page.opened.count == 1)

        page.onEvent?(.playing)
        sut.play(video, from: .videos)
        await settle()
        #expect(page.opened.count == 2)
    }

    @Test("Should continue from where the video stopped, or start again when it had finished", arguments: [
        (40.0, "a@40.0"),
        (95.0, "a@0.0"),
        (100.0, "a@0.0")
    ])
    func resume(saved: Double, expected: String) async {
        save(saved, of: video)
        sut.prepare()
        page.onEvent?(.ready)

        sut.play(video, from: .videos)
        await settle()

        #expect(page.opened == [expected])
        #expect(savedPosition(of: video) == saved)
    }

    // MARK: - Failures

    @Test("Should give up on a video that doesn't open, so that it can be tapped again")
    func timeout() async {
        sut.prepare()
        page.onEvent?(.ready)
        sut.play(video, from: .videos)

        await clock.finish(VideoPlayer.Limit.opening)
        #expect(sut.video == nil)
        #expect(!sut.isPlaying)
        #expect(page.stops == 1)

        sut.play(video, from: .videos)
        await settle()
        #expect(page.opened.count == 2)
    }

    @Test("Should not give up on a video that already appeared, as an ad can come first")
    func adBeforeVideo() async {
        sut.prepare()
        page.onEvent?(.ready)
        sut.play(video, from: .videos)
        page.onEvent?(.presented)

        await clock.finish(VideoPlayer.Limit.opening)

        #expect(sut.video == video)
    }

    @Test("Should load the page again when it fails with a video waiting")
    func reloadsPage() async {
        sut.play(video, from: .videos)
        page.onEvent?(.unavailable)
        await clock.finish(VideoPlayer.Limit.retry)
        #expect(page.loads == 2)

        page.onEvent?(.ready)
        await settle()
        #expect(page.opened == ["a@0.0"])
    }

    @Test("Should load the page again on the next tap after it was lost")
    func lostPage() async {
        await startPlaying()
        page.onEvent?(.unavailable)
        #expect(sut.video == nil)
        #expect(!sut.isPlaying)

        sut.play(video, from: .videos)
        #expect(page.loads == 2)
        page.onEvent?(.ready)
        await settle()
        #expect(page.opened.count == 2)
    }

    @Test("Should close a video refused by YouTube")
    func refused() async {
        sut.prepare()
        page.onEvent?(.ready)
        sut.play(video, from: .videos)
        page.onEvent?(.failed)

        #expect(sut.video == nil)
    }

    // MARK: - Pausing and closing

    @Test("Should save the position when paused, and tell it stopped only if it stays paused")
    func pause() async {
        await startPlaying()

        page.onEvent?(.paused(position(10)))
        page.onEvent?(.playing)
        await clock.finish(VideoPlayer.Limit.settling)
        #expect(sut.isPlaying)
        #expect(savedPosition(of: video) == 10)

        page.onEvent?(.paused(position(20)))
        await clock.finish(VideoPlayer.Limit.settling)
        #expect(!sut.isPlaying)
        #expect(sut.video == video)

        page.onEvent?(.playing)
        #expect(sut.isPlaying)
    }

    @Test("Should save the last position when closed, even if it changed after a pause")
    func close() async {
        await startPlaying()
        page.onEvent?(.paused(position(10)))
        page.position = position(70)

        page.onEvent?(.dismissed)
        await clock.finish(VideoPlayer.Limit.settling)

        #expect(savedPosition(of: video) == 70)
        #expect(sut.video == nil)
        #expect(!sut.isPlaying)
        #expect(page.stops == 1)
    }

    @Test("Should keep playing when it goes to picture in picture")
    func pictureInPicture() async {
        await startPlaying()

        page.onEvent?(.dismissed)
        page.onEvent?(.floating)
        await clock.finish(VideoPlayer.Limit.settling)

        #expect(sut.isPlaying)
        #expect(page.stops == 0)
    }

    @Test("Should close a video that covers the app when another screen needs it, keeping the position")
    func uncoverApp() async {
        await startPlaying()
        page.position = position(40)

        sut.uncoverApp()
        await settle()

        #expect(sut.video == nil)
        #expect(!sut.isPlaying)
        #expect(page.stops == 1)
        #expect(savedPosition(of: video) == 40)
    }

    @Test("Should not close a video in picture in picture when another screen opens")
    func uncoverAppInPictureInPicture() async {
        await startPlaying()
        page.onEvent?(.dismissed)
        page.onEvent?(.floating)

        sut.uncoverApp()
        await settle()
        #expect(sut.isPlaying)
        #expect(page.stops == 0)

        page.onEvent?(.presented)
        sut.uncoverApp()
        await settle()
        #expect(page.stops == 1)
    }

    @Test("Should not close a new video when the picture in picture of the previous one goes away")
    func anotherVideoFromPictureInPicture() async {
        await startPlaying()
        let next = makeVideo(id: "b")
        sut.play(next, from: .videos)
        await settle()

        page.onEvent?(.dismissed)
        await clock.finish(VideoPlayer.Limit.settling)
        #expect(sut.video == next)
        #expect(page.stops == 0)

        page.onEvent?(.presented)
        page.onEvent?(.dismissed)
        await clock.finish(VideoPlayer.Limit.settling)
        #expect(sut.video == nil)
    }

    @Test("Should save the position from time to time and at the end")
    func progress() async {
        await startPlaying()
        page.onEvent?(.progress(position(30)))
        #expect(savedPosition(of: video) == 30)

        page.onEvent?(.ended(position(100)))
        #expect(savedPosition(of: video) == 100)
        #expect(!sut.isPlaying)
    }

    @Test("Should save where the previous video was when another one is opened")
    func anotherVideo() async {
        await startPlaying()
        page.position = position(55)

        let next = makeVideo(id: "b")
        sut.play(next, from: .videos)
        await settle()

        #expect(savedPosition(of: video) == 55)
        #expect(savedPosition(of: next) == nil)
        #expect(sut.video == next)
    }

    @Test("Should not save the position of another video, of an ad or of the very start")
    func foreignPositions() async {
        await startPlaying()

        page.onEvent?(.progress(position(30, of: "b")))
        page.onEvent?(.progress(position(5, duration: 15)))
        page.onEvent?(.progress(position(0)))

        #expect(savedPosition(of: video) == nil)
    }

    @Test("Should not lose the saved position when closed before the video starts")
    func closedBeforeStart() async {
        save(40, of: video)
        sut.prepare()
        page.onEvent?(.ready)
        sut.play(video, from: .videos)
        page.position = position(2)

        sut.stop()
        await settle()

        #expect(savedPosition(of: video) == 40)
    }

    @Test("Should do nothing when there is no video to stop")
    func stopWithoutVideo() {
        sut.stop()

        #expect(page.stops == 0)
    }
}

/// Lets the tasks that are already able to run do so.
@MainActor
private func settle() async {
    for _ in 0..<20 { await Task.yield() }
}
