@testable import MacMagazineUILibrary
import Testing

@Suite("Playback Progress")
struct PlaybackProgressTests {
    @Test("Should give the played share of the duration", arguments: [
        (30.0, "02:00", 0.25),
        (2_753.5, "01:31:47", 0.5),
        (15.0, "60", 0.25)
    ])
    func fraction(current: Double, duration: String, expected: Double) throws {
        let progress = try #require(PlaybackProgress(current: current, duration: duration))

        #expect(abs(progress.fraction - expected) < 0.001)
        #expect(!progress.isFinished)
    }

    @Test("Should have no progress before playing", arguments: [0.0, -1, .nan, .infinity])
    func notPlayed(current: Double) {
        #expect(PlaybackProgress(current: current, duration: "02:00") == nil)
    }

    @Test("Should have no progress when the duration is unknown", arguments: ["", "00", "00:00", "ao vivo", "1:xx"])
    func unknownDuration(duration: String) {
        #expect(PlaybackProgress(current: 30, duration: duration) == nil)
    }

    @Test("Should be finished in the last seconds, and up to the rounding of the duration", arguments: [
        (1_174.0, "19:44"),
        (1_184.0, "19:44"),
        (1_184.9, "19:44"),
        (28.0, "00:30")
    ])
    func finished(current: Double, duration: String) throws {
        let progress = try #require(PlaybackProgress(current: current, duration: duration))

        #expect(progress.isFinished)
        #expect(progress.fraction == 1)
    }

    @Test("Should not be finished just before the last seconds", arguments: [
        (1_173.0, "19:44"),
        (26.0, "00:30")
    ])
    func almostFinished(current: Double, duration: String) throws {
        #expect(try !#require(PlaybackProgress(current: current, duration: duration)).isFinished)
    }

    @Test("Should not trust a duration shorter than the played time")
    func positionBeyondTheEnd() {
        #expect(PlaybackProgress(current: 600, duration: "01:30") == nil)
    }

    @Test("Should give the length of a formatted duration only when it is known")
    func length() {
        #expect(PlaybackProgress.length(of: "1:00:37") == 3_637)
        #expect(PlaybackProgress.length(of: "") == nil)
        #expect(PlaybackProgress.length(of: "ao vivo") == nil)
    }
}
