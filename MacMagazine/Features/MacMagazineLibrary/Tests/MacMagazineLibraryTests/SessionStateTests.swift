import Foundation
@testable import MacMagazineLibrary
import Testing

@Suite("SessionState Tests")
@MainActor
struct SessionStateTests {

    @Test("resetFetchedContent should clear every fetched flag")
    func resetClearsFetchedFlags() {
        let sut = SessionState()
        sut.hasFetchedFeed = true
        sut.hasFetchedVideos = true
        sut.hasFetchedPodcasts = true

        sut.resetFetchedContent()

        #expect(!sut.hasFetchedFeed)
        #expect(!sut.hasFetchedVideos)
        #expect(!sut.hasFetchedPodcasts)
    }

    @Test("resetFetchedContent should publish a new reload token each time")
    func resetChangesReloadToken() {
        let sut = SessionState()
        let initial = sut.contentResetToken

        sut.resetFetchedContent()
        let first = sut.contentResetToken
        sut.resetFetchedContent()

        #expect(first != initial)
        #expect(sut.contentResetToken != first)
    }

    @Test("resetFetchedContent should not touch playback state")
    func resetKeepsPlaybackState() {
        let sut = SessionState()
        sut.isPlayingPodcasts = true

        sut.resetFetchedContent()

        #expect(sut.isPlayingPodcasts)
    }
}
