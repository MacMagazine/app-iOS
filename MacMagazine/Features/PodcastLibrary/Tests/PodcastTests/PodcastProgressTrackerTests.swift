import FeedLibrary
import Foundation
import MacMagazineLibrary
@testable import PodcastLibrary
import SwiftData
import Testing

@Suite("PodcastProgressTracker Tests")
@MainActor
struct PodcastProgressTrackerTests {
    private let storage = Database(models: [PodcastDB.self], inMemory: true)
    private let tracker = PodcastProgressTracker()

    private func episode(_ postId: String = "1", duration: String = "50:00", current: Double = 0) -> PodcastDB {
        let podcast = PodcastDB(postId: postId, duration: duration, current: current)
        storage.context.insert(podcast)
        try? storage.context.save()
        return podcast
    }

    private func stored(_ postId: String) throws -> [PodcastDB] {
        try storage.context.fetch(FetchDescriptor(predicate: #Predicate<PodcastDB> { $0.postId == postId }))
    }

    // MARK: - Where to start

    @Test("Should start from the saved position, or from the beginning when finished", arguments: [
        (0.0, 0.0), (600.0, 600.0), (2_995.0, 0.0), (3_000.0, 0.0)
    ])
    func start(current: Double, expected: Double) {
        #expect(tracker.begin(episode(current: current), using: nil) == expected)
    }

    @Test("Should resume when the duration is unknown")
    func startWithoutDuration() {
        #expect(tracker.begin(episode(duration: "", current: 600), using: nil) == 600)
    }

    // MARK: - Playing

    @Test("Should save from time to time while playing, and not at every moment")
    func periodicSave() {
        let podcast = episode()
        _ = tracker.begin(podcast, using: nil)

        tracker.advance(to: 10)
        tracker.advance(to: 29.5)
        #expect(podcast.current == 0)
        #expect(podcast.progressModifiedAt == .distantPast)

        tracker.advance(to: 30)
        #expect(podcast.current == 30)
        #expect(podcast.progressModifiedAt != .distantPast)

        tracker.advance(to: 59)
        #expect(podcast.current == 30)
        tracker.advance(to: 60)
        #expect(podcast.current == 60)
    }

    @Test("Should not save again without a new position")
    func savesOnce() {
        let podcast = episode()
        _ = tracker.begin(podcast, using: nil)
        tracker.advance(to: 12)
        tracker.save()
        podcast.updateProgress(999)

        tracker.save()

        #expect(podcast.current == 999)
    }

    @Test("Should ignore invalid times", arguments: [Double.nan, .infinity, -1])
    func invalidTimes(time: Double) {
        let podcast = episode(current: 600)
        _ = tracker.begin(podcast, using: nil)

        tracker.move(to: time)
        tracker.save()

        #expect(podcast.current == 600)
    }

    // MARK: - Switching

    @Test("Should save the previous episode without touching the new one")
    func switching() {
        let first = episode("1")
        let second = episode("2", current: 100)
        _ = tracker.begin(first, using: nil)
        tracker.advance(to: 20)

        #expect(tracker.begin(second, using: nil) == 100)
        tracker.save()

        #expect(first.current == 20)
        #expect(second.current == 100)
        #expect(second.progressModifiedAt == .distantPast)
    }

    // MARK: - Ending

    @Test("Should save the end known by the feed, whatever the real length of the audio", arguments: [
        2_990.0, 3_000.0, 3_019.0
    ])
    func finish(length: Double) throws {
        let podcast = episode()
        _ = tracker.begin(podcast, using: nil)
        tracker.advance(to: length)

        tracker.finish(length: length)

        #expect(podcast.current == 3_000)
        #expect(try #require(podcast.playbackProgress).isFinished)
    }

    @Test("Should count as finished when leaving in the last seconds of a longer audio")
    func leavingAtTheEnd() throws {
        let podcast = episode()
        _ = tracker.begin(podcast, using: nil)

        tracker.move(to: 3_015)
        tracker.save(length: 3_019)

        #expect(try #require(podcast.playbackProgress).isFinished)
    }

    @Test("Should use the length of the audio when the feed has no duration")
    func finishWithoutDuration() {
        let podcast = episode(duration: "")
        _ = tracker.begin(podcast, using: nil)

        tracker.finish(length: 1_200)

        #expect(podcast.current == 1_200)
    }

    @Test("Should stay finished until really played again")
    func replay() {
        let podcast = episode(current: 3_000)
        _ = tracker.begin(podcast, using: nil)

        tracker.advance(to: 0.4)
        tracker.save()
        #expect(podcast.current == 3_000)

        tracker.advance(to: 5)
        tracker.save()
        #expect(podcast.current == 5)
    }

    @Test("Should stay finished after ending, until played again")
    func replayAfterEnding() {
        let podcast = episode()
        _ = tracker.begin(podcast, using: nil)
        tracker.finish(length: 3_000)

        tracker.save()
        #expect(podcast.current == 3_000)

        tracker.advance(to: 8)
        tracker.save()
        #expect(podcast.current == 8)
    }

    // MARK: - Episodes that are not in the database

    @Test("Should store an episode found only by the remote search once it is played")
    func remoteEpisode() throws {
        let remote = PodcastDB(postId: "old", duration: "50:00")
        _ = tracker.begin(remote, using: storage.context)
        #expect(try stored("old").isEmpty)

        tracker.advance(to: 20)
        tracker.save()
        tracker.advance(to: 40)
        tracker.save()

        #expect(try stored("old").map(\.current) == [40])
    }

    @Test("Should use the stored record of a remote result")
    func remoteEpisodeAlreadyStored() throws {
        _ = episode("1", current: 700)
        let remote = PodcastDB(postId: "1", duration: "50:00")

        #expect(tracker.begin(remote, using: storage.context) == 700)
        tracker.advance(to: 720)
        tracker.save()

        #expect(try stored("1").map(\.current) == [720])
        #expect(remote.current == 720)
    }

    @Test("Should not bring back an episode deleted while playing")
    func deletedEpisode() throws {
        let podcast = episode()
        _ = tracker.begin(podcast, using: storage.context)
        PodcastDB.deleteNonFavorites(using: storage.context)

        tracker.advance(to: 45)
        tracker.finish(length: 3_000)

        #expect(try stored("1").isEmpty)
    }
}
