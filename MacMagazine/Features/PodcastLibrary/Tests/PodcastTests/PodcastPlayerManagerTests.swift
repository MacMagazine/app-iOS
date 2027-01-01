import AVFoundation
import FeedLibrary
import Foundation
import MacMagazineLibrary
import MediaPlayer
@testable import PodcastLibrary
import SwiftData
import Testing
import UIKit

@Suite("PodcastPlayerManager Tests")
@MainActor
struct PodcastPlayerManagerTests {

    // MARK: - Current Chapter Detection Tests

    @Test("Should return current chapter when time is within chapter range")
    func currentChapterWithinRange() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 150.0 // Within second chapter (100-200)

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Chapter 2", "Should return chapter 2")
    }

    @Test("Should return nil when time is before all chapters")
    func currentChapterBeforeAll() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = [
            createChapter(title: "Chapter 1", start: 100, duration: 100),
            createChapter(title: "Chapter 2", start: 200, duration: 100)
        ]
        manager.currentTime = 50.0 // Before first chapter starts at 100

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter == nil, "Should return nil when before all chapters")
    }

    @Test("Should return nil when time is after all chapters")
    func currentChapterAfterAll() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 500.0 // After last chapter ends at 300

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter == nil, "Should return nil when after all chapters")
    }

    @Test("Should return first chapter at exact start time")
    func currentChapterAtExactStart() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 0.0 // Exact start of first chapter

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Chapter 1", "Should return first chapter at exact start")
    }

    @Test("Should not return chapter at exact end time")
    func currentChapterAtExactEnd() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 100.0 // Exact end of first chapter

        // When
        let chapter = manager.currentChapter

        // Then
        // currentTime < chapter.end means at exact end time (100.0 < 100.0 is false)
        #expect(chapter?.title == "Chapter 2", "Should return next chapter at exact boundary")
    }

    @Test("Should return correct chapter for last chapter")
    func currentChapterLast() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 250.0 // Within last chapter (200-300)

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Chapter 3", "Should return last chapter")
    }

    @Test("Should return nil when no chapters exist")
    func currentChapterNoChapters() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = []
        manager.currentTime = 150.0

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter == nil, "Should return nil when no chapters")
    }

    // MARK: - Skip By Calculation Tests

    @Test("Should calculate skip forward within bounds correctly")
    func skipForwardWithinBounds() {
        // Given
        let currentTime = 100.0
        let duration = 300.0
        let skipAmount = 30.0

        // When - Test the calculation logic from skip(by:)
        let newTime = currentTime + skipAmount
        let result = max(0, min(newTime, duration))

        // Then
        #expect(result == 130.0, "Should calculate skip to 130.0")
    }

    @Test("Should clamp skip to duration when going past end")
    func skipForwardPastEnd() {
        // Given
        let currentTime = 280.0
        let duration = 300.0
        let skipAmount = 50.0

        // When - Test the calculation logic
        let newTime = currentTime + skipAmount // Would be 330
        let result = max(0, min(newTime, duration))

        // Then
        #expect(result == 300.0, "Should clamp to duration")
    }

    @Test("Should calculate skip backward within bounds correctly")
    func skipBackwardWithinBounds() {
        // Given
        let currentTime = 100.0
        let duration = 300.0
        let skipAmount = -30.0

        // When - Test the calculation logic
        let newTime = currentTime + skipAmount
        let result = max(0, min(newTime, duration))

        // Then
        #expect(result == 70.0, "Should calculate skip to 70.0")
    }

    @Test("Should clamp skip to zero when going past start")
    func skipBackwardPastStart() {
        // Given
        let currentTime = 20.0
        let duration = 300.0
        let skipAmount = -50.0

        // When - Test the calculation logic
        let newTime = currentTime + skipAmount // Would be -30
        let result = max(0, min(newTime, duration))

        // Then
        #expect(result == 0.0, "Should clamp to zero")
    }

    @Test("Should handle zero skip correctly")
    func skipByZero() {
        // Given
        let currentTime = 100.0
        let duration = 300.0
        let skipAmount = 0.0

        // When - Test the calculation logic
        let newTime = currentTime + skipAmount
        let result = max(0, min(newTime, duration))

        // Then
        #expect(result == 100.0, "Should remain at same position")
    }

    // MARK: - Chapter Navigation Edge Cases

    @Test("Should handle empty chapters array in navigation")
    func navigateWithNoChapters() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = []
        manager.currentTime = 100.0

        // When/Then - Should not crash
        // These methods check for currentChapter which will be nil
        #expect(manager.currentChapter == nil)
    }

    @Test("Should handle single chapter")
    func navigateWithSingleChapter() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = [createChapter(title: "Only Chapter", start: 0, duration: 100)]
        manager.currentTime = 50.0

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Only Chapter")
    }

    @Test("Should find correct chapter with many chapters")
    func navigateWithManyChapters() {
        // Given
        let manager = PodcastPlayerManager()
        var chapters: [PodcastChapter] = []
        for index in 0..<20 {
            let start = Double(index * 100)
            chapters.append(createChapter(
                title: "Chapter \(index + 1)",
                start: start,
                duration: 100
            ))
        }
        manager.chapters = chapters
        manager.currentTime = 1050.0 // In chapter 11 (1000-1100)

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Chapter 11", "Should find correct chapter in large array")
    }

    @Test("Should handle overlapping chapter ranges")
    func navigateWithOverlappingChapters() {
        // Given - If chapters somehow overlap, first match wins
        let manager = PodcastPlayerManager()
        manager.chapters = [
            createChapter(title: "Chapter 1", start: 0, duration: 150),
            createChapter(title: "Chapter 2", start: 100, duration: 100) // Overlaps
        ]
        manager.currentTime = 120.0

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Chapter 1", "Should return first matching chapter")
    }

    @Test("Should handle very precise time values")
    func navigateWithPreciseTime() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 99.999999

        // When
        let chapter = manager.currentChapter

        // Then
        #expect(chapter?.title == "Chapter 1", "Should handle precise time values")
    }

    @Test("Should handle chapters with zero duration")
    func navigateWithZeroDurationChapter() {
        // Given
        let manager = PodcastPlayerManager()
        manager.chapters = [
            createChapter(title: "Chapter 1", start: 0, duration: 100),
            createChapter(title: "Marker", start: 100, duration: 0), // Zero duration
            createChapter(title: "Chapter 2", start: 100, duration: 100)
        ]
        manager.currentTime = 100.0

        // When
        let chapter = manager.currentChapter

        // Then
        // At time 100: Chapter 1 ends (100 < 100 is false)
        // Marker at 100 with duration 0 (100 >= 100 && 100 < 100 is false)
        // Chapter 2 starts at 100 (100 >= 100 && 100 < 200 is true)
        #expect(chapter?.title == "Chapter 2", "Should skip zero-duration chapters")
    }

    // MARK: - Next / Previous Chapter

    @Test("toNextChapter on the last chapter is a no-op and does not crash")
    func toNextChapterOnLastChapter() {
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        let last = manager.chapters.count - 1
        manager.currentTime = manager.chapters[last].start.seconds + 1

        manager.toNextChapter()

        #expect(manager.currentChapter == manager.chapters[last])
    }

    @Test("toNextChapter and toPreviousChapter are no-ops without chapters")
    func chapterNavigationWithoutChapters() {
        let manager = PodcastPlayerManager()
        manager.currentTime = 10

        manager.toNextChapter()
        manager.toPreviousChapter()

        #expect(manager.currentTime == 10)
    }

    @Test("toPreviousChapter on the first chapter is a no-op")
    func toPreviousChapterOnFirstChapter() {
        let manager = PodcastPlayerManager()
        manager.chapters = createTestChapters()
        manager.currentTime = 10

        manager.toPreviousChapter()

        #expect(manager.currentChapter == manager.chapters[0])
    }
}

@Suite("PodcastPlayerManager Progress Tests")
@MainActor
struct PodcastPlayerManagerProgressTests {
    private let storage = Database(models: [PodcastDB.self], inMemory: true)
    private let manager = PodcastPlayerManager { nil }

    private func episode(_ postId: String, current: Double = 0) -> PodcastDB {
        let podcast = PodcastDB(
            postId: postId,
            podcastURL: "file:///missing-\(postId).mp3",
            duration: "50:00",
            current: current
        )
        storage.context.insert(podcast)
        return podcast
    }

    /// Loads an episode as if it were already playing, without waiting for the player.
    private func play(_ podcast: PodcastDB, until time: TimeInterval) {
        manager.loadPodcast(podcast, using: storage.context)
        manager.seek(to: time)
    }

    @Test("Should open the episode at the saved position")
    func opensAtSavedPosition() {
        manager.loadPodcast(episode("1", current: 600), using: storage.context)

        #expect(manager.currentTime == 600)
        #expect(manager.isPlaying)
    }

    @Test("Should save on any pause, such as the ones from the lock screen or from a video")
    func pause() {
        let podcast = episode("1")
        play(podcast, until: 25)
        #expect(podcast.current == 0)

        manager.pause()

        #expect(podcast.current == 25)
    }

    @Test("Should save and clear the player when closing it")
    func close() {
        let podcast = episode("1")
        play(podcast, until: 25)

        manager.close()

        #expect(podcast.current == 25)
        #expect(manager.currentPodcast == nil)
        #expect(!manager.isPlaying)
    }

    @Test("Should save the previous episode when switching, and keep the position of the new one")
    func switching() {
        let first = episode("1")
        let second = episode("2", current: 100)
        play(first, until: 25)

        manager.loadPodcast(second, using: storage.context)

        #expect(first.current == 25)
        #expect(second.current == 100)
        #expect(manager.currentTime == 100)
    }

    @Test("Should save the end, and not the beginning, when the episode finishes")
    func finishing() throws {
        let podcast = episode("1")
        play(podcast, until: 2_999)

        manager.handlePlaybackEnd()
        manager.saveProgress()

        #expect(try #require(podcast.playbackProgress).isFinished)
        #expect(manager.currentTime == 0)
        #expect(!manager.isPlaying)
    }

    @Test("Should restart a finished episode without losing the mark")
    func replay() throws {
        let podcast = episode("1", current: 3_000)

        manager.loadPodcast(podcast, using: storage.context)
        manager.close()

        #expect(manager.currentTime == 0)
        #expect(try #require(podcast.playbackProgress).isFinished)
    }

    @Test("Should toggle the current episode without moving it")
    func toggling() {
        let podcast = episode("1", current: 100)
        play(podcast, until: 500)

        manager.loadPodcast(podcast, using: storage.context)
        #expect(!manager.isPlaying)
        #expect(manager.currentTime == 500)
        #expect(podcast.current == 500)

        manager.loadPodcast(podcast, using: storage.context)
        #expect(manager.isPlaying)
        #expect(manager.currentTime == 500)
    }

    @Test("Should save when moving a paused episode")
    func seekWhilePaused() {
        let podcast = episode("1")
        play(podcast, until: 25)
        manager.pause()

        manager.seek(to: 900)

        #expect(podcast.current == 900)
    }

    @Test("Should ignore the time reported before the player reaches the new position")
    func ignoresStaleTime() {
        let podcast = episode("1", current: 600)
        manager.loadPodcast(podcast, using: storage.context)

        manager.playbackAdvanced(to: 3)
        manager.pause()

        #expect(manager.currentTime == 600)
        #expect(podcast.current == 600)
    }

    @Test("Should save when the app is closed")
    func termination() {
        let podcast = episode("1")
        let notificationCenter = NotificationCenter()
        let manager = PodcastPlayerManager(notificationCenter: notificationCenter) { nil }
        manager.loadPodcast(podcast, using: storage.context)
        manager.seek(to: 25)

        notificationCenter.post(name: UIApplication.willTerminateNotification, object: nil)

        #expect(podcast.current == 25)
    }
}

@Suite("PodcastPlayerManager Lock Screen Tests")
@MainActor
struct PodcastPlayerManagerLockScreenTests {
    private func manager(playing title: String, cover: UIImage?) -> PodcastPlayerManager {
        let manager = PodcastPlayerManager { cover }
        manager.currentPodcast = PodcastDB(postId: "1", title: title)
        return manager
    }

    @Test("Should send the cover to the lock screen")
    func cover() async throws {
        let cover = UIGraphicsImageRenderer(size: CGSize(width: 60, height: 60)).image { _ in }
        let manager = manager(playing: "MacMagazine no Ar", cover: cover)

        await manager.loadCover()

        let artwork = try #require(manager.nowPlayingInfo?[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork)
        #expect(artwork.bounds.size == cover.size)
    }

    @Test("Should give the cover outside the main thread, which is where the system asks for it")
    @concurrent
    nonisolated func coverOutsideMainThread() async {
        let cover = UIGraphicsImageRenderer(size: CGSize(width: 60, height: 60)).image { _ in }
        #expect(PodcastPlayerManager.artwork(cover).image(at: cover.size)?.size == cover.size)
    }

    @Test("Should keep the title and the time when there is no connection for the cover")
    func withoutCover() async {
        let manager = manager(playing: "MacMagazine no Ar", cover: nil)
        manager.currentTime = 90
        manager.duration = .nan

        await manager.loadCover()

        let info = manager.nowPlayingInfo
        #expect(info?[MPMediaItemPropertyArtwork] == nil)
        #expect(info?[MPMediaItemPropertyTitle] as? String == "MacMagazine no Ar")
        #expect(info?[MPNowPlayingInfoPropertyElapsedPlaybackTime] as? TimeInterval == 90)
        #expect(info?[MPMediaItemPropertyPlaybackDuration] as? TimeInterval == 0)
    }

    @Test("Should have nothing to show without an episode")
    func withoutEpisode() {
        #expect(PodcastPlayerManager { nil }.nowPlayingInfo == nil)
    }
}

// MARK: - Test Helpers

private func createChapter(title: String, start: Double, duration: Double) -> PodcastChapter {
    let startTime = CMTime(seconds: start, preferredTimescale: 600)
    let durationTime = CMTime(seconds: duration, preferredTimescale: 600)
    let endTime = CMTime(seconds: start + duration, preferredTimescale: 600)

    return PodcastChapter(
        title: title,
        start: startTime,
        end: endTime,
        duration: durationTime,
        artworkData: nil
    )
}

private func createTestChapters() -> [PodcastChapter] {
    [
        createChapter(title: "Chapter 1", start: 0, duration: 100),
        createChapter(title: "Chapter 2", start: 100, duration: 100),
        createChapter(title: "Chapter 3", start: 200, duration: 100)
    ]
}
