import Foundation
import Testing
@testable import VideosLibrary

@Suite("Video Opener")
@MainActor
struct VideoOpenerTests {
    private let clock = FakeClock()
    private let video = VideoOpener.Request(videoId: "a", time: 0)

    @Test("Should leave the video to the package when the player is ready")
    func playerReady() async {
        let page = FakePage(states: [5, 3, 1])
        let result = await open(video, using: makeOpener(page))

        #expect(result == Result(cues: 0, failures: 0))
        #expect(page.cued.isEmpty)
    }

    @Test("Should send a video tapped before the player was ready, once it is")
    func tappedTooEarly() async {
        let page = FakePage(states: [nil, nil, nil, -1, 3, 1])
        let result = await open(VideoOpener.Request(videoId: "a", time: 42), using: makeOpener(page))

        #expect(result == Result(cues: 1, failures: 0))
        #expect(page.cued == [VideoOpener.Request(videoId: "a", time: 42)])
        #expect(page.reloads == 0)
    }

    @Test("Should wait for a player that joins the screen after the tap")
    func tappedBeforePlayer() async {
        let page = FakePage(states: [nil, -1, 1])
        let opener = makeOpener()
        var cues = 0

        let task = opener.open(video, onCue: { cues += 1 }, onFailure: { Issue.record("Video failed") })
        opener.attach(page)
        await task?.value

        #expect(cues == 1)
        #expect(page.cued == [video])
    }

    @Test("Should open only the last video tapped before the player was ready")
    func lastTapWins() async {
        let page = FakePage(states: [nil, nil, nil, nil, -1, 1])
        let opener = makeOpener(page)
        let other = VideoOpener.Request(videoId: "b", time: 0)

        let first = opener.open(video, onCue: {}, onFailure: { Issue.record("Replaced video failed") })
        let result = await open(other, using: opener)
        await first?.value

        #expect(result == Result(cues: 1, failures: 0))
        #expect(page.cued == [other])
    }

    @Test("Should ignore a repeated selection while the video is opening")
    func repeatedSelection() async {
        let page = FakePage(states: [nil, -1, 1])
        let opener = makeOpener(page)

        let first = opener.open(video, onCue: {}, onFailure: {})
        #expect(opener.open(video, onCue: {}, onFailure: {}) == nil)
        await first?.value

        #expect(page.cued == [video])
    }

    @Test("Should fail when the video does not start, and send it itself on the next tap")
    func retryAfterFailure() async {
        let page = FakePage(states: [3])
        let opener = makeOpener(page)

        #expect(await open(video, using: opener) == Result(cues: 0, failures: 1))
        #expect(page.cued.isEmpty)

        page.states = [3, 5, 1]
        #expect(await open(video, using: opener) == Result(cues: 1, failures: 0))
        #expect(page.cued == [video])
    }

    @Test("Should ask the player to start a finished video over, before the package sends it")
    func finishedVideo() async {
        let page = FakePage(states: [5, 3, 1])
        let finished = VideoOpener.Request(videoId: "a", time: 59, isFinished: true)
        let result = await open(finished, using: makeOpener(page))

        #expect(result == Result(cues: 0, failures: 0))
        #expect(page.startedOver == ["a"])
    }

    @Test("Should start a finished video over when sending it itself")
    func finishedVideoTappedTooEarly() async {
        let page = FakePage(states: [nil, -1, 1])
        let finished = VideoOpener.Request(videoId: "a", time: 59, isFinished: true)
        let result = await open(finished, using: makeOpener(page))

        #expect(result == Result(cues: 1, failures: 0))
        #expect(page.cued == [video])
    }

    @Test("Should not start over a video that was not finished")
    func unfinishedVideo() async {
        let page = FakePage(states: [5, 3, 1])
        _ = await open(VideoOpener.Request(videoId: "a", time: 42), using: makeOpener(page))

        #expect(page.startedOver.isEmpty)
    }

    @Test("Should reload a page that never became ready")
    func reloadsStuckPage() async {
        let page = FakePage(states: [nil])
        page.statesAfterReload = [nil, -1, 1]
        let opener = makeOpener(page)
        clock.advance(by: .seconds(60))

        let result = await open(video, using: opener)

        #expect(result == Result(cues: 1, failures: 0))
        #expect(page.reloads == 1)
        #expect(page.cued == [video])
    }

    @Test("Should give up without a connection")
    func givesUp() async {
        let page = FakePage(states: [nil])
        let result = await open(video, using: makeOpener(page))

        #expect(result == Result(cues: 0, failures: 1))
        #expect(page.cued.isEmpty)
    }

    @Test("Should not open a video after leaving the screen")
    func leftScreen() async {
        let page = FakePage(states: [nil, nil, -1])
        page.leavesScreenAfter = 2
        let result = await open(video, using: makeOpener(page))

        #expect(result == Result(cues: 0, failures: 1))
        #expect(page.cued.isEmpty)
    }
}

private extension VideoOpenerTests {
    struct Result: Equatable {
        var cues = 0
        var failures = 0
    }

    func makeOpener(_ page: FakePage? = nil) -> VideoOpener {
        let opener = VideoOpener(now: { clock.now }, sleep: { duration in
            clock.advance(by: duration)
            await Task.yield()
        })
        if let page {
            opener.attach(page)
        }
        return opener
    }

    func open(_ request: VideoOpener.Request, using opener: VideoOpener) async -> Result {
        var result = Result()
        await opener.open(request, onCue: { result.cues += 1 }, onFailure: { result.failures += 1 })?.value
        return result
    }
}

@MainActor
private final class FakeClock {
    private(set) var now = ContinuousClock.now

    func advance(by duration: Duration) {
        now += duration
    }
}

/// Goes through `states`, one for each check, and stays in the last one.
@MainActor
private final class FakePage: VideoPlayerPage {
    var states: [Int?]
    var statesAfterReload: [Int?] = []
    var leavesScreenAfter = Int.max
    private(set) var cued: [VideoOpener.Request] = []
    private(set) var startedOver: [String] = []
    private(set) var reloads = 0
    private var checks = 0

    init(states: [Int?]) {
        self.states = states
    }

    var isOnScreen: Bool { checks < leavesScreenAfter }

    func playerState() async -> Int? {
        checks += 1
        return states.count > 1 ? states.removeFirst() : states[0]
    }

    func cue(_ videoId: String, time: Double) {
        cued.append(VideoOpener.Request(videoId: videoId, time: time))
    }

    func startNextCueFromBeginning(of videoId: String) {
        startedOver.append(videoId)
    }

    func reloadPage() {
        reloads += 1
        states = statesAfterReload
    }
}
