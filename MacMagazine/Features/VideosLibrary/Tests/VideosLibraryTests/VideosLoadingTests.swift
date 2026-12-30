import Testing
import UIComponentsLibrary
@testable import VideosLibrary

@Suite("Videos Loading")
@MainActor
struct VideosLoadingTests {
    @Test("Waits before and during the first fetch")
    func waitsForFirstFetch() {
        #expect(VideosViewModel.isAwaitingVideos(status: .idle, hasFetched: false, visibleCount: 0, storedCount: 0))
        #expect(VideosViewModel.isAwaitingVideos(status: .loading, hasFetched: false, visibleCount: 0, storedCount: 0))
    }

    @Test("Waits while saved videos have not reached the screen")
    func waitsForSavedVideos() {
        #expect(VideosViewModel.isAwaitingVideos(status: .done, hasFetched: true, visibleCount: 0, storedCount: 12))
    }

    @Test("Stops waiting once videos are on screen")
    func stopsWhenVisible() {
        #expect(!VideosViewModel.isAwaitingVideos(status: .done, hasFetched: true, visibleCount: 12, storedCount: 12))
    }

    @Test("Leaves the error and empty messages to the list", arguments: [APIStatus.error(reason: "offline"), .done, .idle])
    func showsRealFailures(status: APIStatus) {
        #expect(!VideosViewModel.isAwaitingVideos(status: status, hasFetched: true, visibleCount: 0, storedCount: 0))
    }

    @Test("Starts over when the cache was cleared and no fetch is left to run", arguments: [APIStatus.error(reason: "cancelled"), .done])
    func startsOverAfterClearing(status: APIStatus) {
        #expect(VideosViewModel.needsFreshStart(status: status, hasFetched: false))
    }

    @Test("Leaves a fetch about to run or running alone", arguments: [APIStatus.idle, .loading])
    func keepsPendingFetch(status: APIStatus) {
        #expect(!VideosViewModel.needsFreshStart(status: status, hasFetched: false))
    }

    @Test("Never starts over once the videos were fetched", arguments: [APIStatus.error(reason: "offline"), .done])
    func keepsFetchedVideos(status: APIStatus) {
        #expect(!VideosViewModel.needsFreshStart(status: status, hasFetched: true))
    }
}
