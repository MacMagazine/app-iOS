import FeedLibrary
import Foundation
import MacMagazineUILibrary
import SwiftData

/// Decides when and what to save as the position of the episode being played.
@MainActor
final class PodcastProgressTracker {
    // Every save may be sent to iCloud, so playing alone saves only from time to time.
    private let saveInterval: TimeInterval = 30
    // Opening an episode and leaving right away does not count as playing it.
    private let minimumPlayed: TimeInterval = 1

    private var podcast: PodcastDB?
    private var postId = ""
    private var context: ModelContext?
    private var isTransient = false

    private var position: TimeInterval = 0
    private var savedPosition: TimeInterval = 0
    private var hasUnsavedPosition = false

    /// Saves the previous episode and starts following a new one.
    ///
    /// - Returns: Where to start playing. Finished episodes start over, but keep their
    ///   saved position until they are really played again.
    func begin(_ podcast: PodcastDB, using context: ModelContext?) -> TimeInterval {
        save()

        self.podcast = podcast
        self.context = podcast.modelContext ?? context
        postId = podcast.postId
        isTransient = podcast.modelContext == nil

        let source = storedRecord ?? podcast
        let isFinished = source.playbackProgress?.isFinished ?? false
        position = isFinished ? 0 : max(0, source.current)
        savedPosition = position
        hasUnsavedPosition = false
        return position
    }

    func isTracking(_ podcast: PodcastDB) -> Bool {
        self.podcast != nil && postId == podcast.postId
    }

    /// Follows the playback, saving from time to time.
    func advance(to time: TimeInterval) {
        let played = abs(time - savedPosition)
        guard hasUnsavedPosition || played >= minimumPlayed, move(to: time) else { return }
        if played >= saveInterval {
            save()
        }
    }

    /// Registers a position without saving it.
    @discardableResult
    func move(to time: TimeInterval) -> Bool {
        guard podcast != nil, time.isFinite, time >= 0, time != position else { return false }
        position = time
        hasUnsavedPosition = true
        return true
    }

    /// - Parameter length: Real length of the audio, when known. It may differ from the feed's.
    func save(length: TimeInterval = .nan) {
        guard hasUnsavedPosition else { return }
        let isEnding = length > 0 && PlaybackProgress.isEnding(at: position, of: length)
        store(isEnding ? endPosition(length: length) : position)
    }

    /// Saves the episode as finished, ready to be played again from the beginning.
    func finish(length: TimeInterval) {
        store(endPosition(length: length))
        position = 0
        savedPosition = 0
    }

    func end(length: TimeInterval = .nan) {
        save(length: length)
        podcast = nil
        context = nil
    }
}

private extension PodcastProgressTracker {
    var storedRecord: PodcastDB? {
        guard let podcast else { return nil }
        if podcast.modelContext != nil, !podcast.isDeleted { return podcast }

        let postId = postId
        let descriptor = FetchDescriptor(predicate: #Predicate<PodcastDB> { $0.postId == postId })
        return (try? context?.fetch(descriptor))?.first
    }

    // The audio may be some seconds longer or shorter than the duration in the feed, and the
    // progress bar only knows the latter.
    func endPosition(length: TimeInterval) -> TimeInterval {
        podcast.flatMap { PlaybackProgress.length(of: $0.duration) } ?? (length > 0 ? length : position)
    }

    func store(_ time: TimeInterval) {
        hasUnsavedPosition = false
        savedPosition = time
        guard let podcast, let context else { return }

        if let record = storedRecord {
            record.updateProgress(time)
            if isTransient, record !== podcast {
                podcast.updateProgress(time)
            }
        } else if isTransient {
            // Older episodes found by the remote search are not in the database yet.
            podcast.updateProgress(time)
            context.insert(podcast)
            isTransient = false
        }
        try? context.save()
    }
}
