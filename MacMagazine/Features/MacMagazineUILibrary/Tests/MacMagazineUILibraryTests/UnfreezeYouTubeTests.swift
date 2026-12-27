import Foundation
import JavaScriptCore
@testable import MacMagazineUILibrary
import Testing

@Suite("Unfreeze YouTube Script")
@MainActor
struct UnfreezeYouTubeTests {
    @Test("Should pause and play a video whose time stands still")
    func frozen() throws {
        let page = try FakeYouTubePage()

        page.startPlaying()
        page.runTimer()

        #expect(page.calls == ["pause", "play"])
    }

    @Test("Should leave alone a video that is moving")
    func moving() throws {
        let page = try FakeYouTubePage()

        page.startPlaying()
        page.set("currentTime = 13.2")
        page.runTimer()

        #expect(page.calls.isEmpty)
    }

    @Test("Should leave alone a video that has a reason to stand still", arguments: [
        "paused = true", "ended = true", "seeking = true", "readyState = 2", "webkitCurrentPlaybackTargetIsWireless = true"
    ])
    func standingStill(state: String) throws {
        let page = try FakeYouTubePage()

        page.startPlaying()
        page.set(state)
        page.runTimer()

        #expect(page.calls.isEmpty)
    }

    @Test("Should give up on a video that stays frozen, and try again once it has moved")
    func givesUp() throws {
        let page = try FakeYouTubePage()

        for _ in 0..<8 {
            page.startPlaying()
            page.runTimer()
        }
        #expect(page.calls.count == 10)

        page.startPlaying()
        page.set("currentTime = 20")
        page.runTimer()
        page.startPlaying()
        page.runTimer()
        #expect(page.calls.count == 12)
    }

    @Test("Should not touch videos of other sites")
    func otherSites() throws {
        let page = try FakeYouTubePage(host: "macmagazine.com.br")

        page.startPlaying()
        page.runTimer()

        #expect(page.calls.isEmpty)
    }
}

@MainActor
private final class FakeYouTubePage {
    private let context: JSContext

    init(host: String = "www.youtube.com") throws {
        context = try #require(JSContext())
        context.evaluateScript("""
            var location = { hostname: '\(host)' }, listeners = [], timer = null, calls = [];
            var document = { addEventListener: function(name, listener) { if (name === 'playing') listeners.push(listener); } };
            function setTimeout(callback) { timer = callback; }
            function clearTimeout() { timer = null; }
            var video = {
              currentTime: 12.7, paused: false, ended: false, seeking: false, readyState: 4,
              pause: function() { calls.push('pause'); },
              play: function() { calls.push('play'); return Promise.resolve(); }
            };
            """)
        context.evaluateScript(MMWebViewUserScripts.unfreezeYouTube.source)
    }

    var calls: [String] { context.evaluateScript("calls").toArray() as? [String] ?? [] }

    func set(_ state: String) {
        context.evaluateScript("video.\(state)")
    }

    func startPlaying() {
        context.evaluateScript("listeners.forEach(function(listener) { listener({ target: video }); })")
    }

    func runTimer() {
        context.evaluateScript("if (timer) { var run = timer; timer = null; run(); }")
    }
}
