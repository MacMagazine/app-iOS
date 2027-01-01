import FeedLibrary
import Foundation
import MacMagazineLibrary
@testable import SearchLibrary
import SwiftData
import Testing
import VideosLibrary

@Suite("Opened Results Tests")
@MainActor
struct OpenedResultsTests {
    private let storage = Database(models: [FeedDB.self, RecentSearchDB.self], inMemory: true)

    @Test("Should store a website result when it is opened")
    func storesRemoteResult() throws {
        let remote = FeedDB(postId: "1", title: "Remote")
        let sut = SearchViewModel(storage: storage, videoCatalog: VideoCatalog())
        sut.results = [remote.toSearchResult()]

        sut.storeOpenedResult(remote)

        #expect(try storedPosts().map(\.postId) == ["1"])
        #expect(sut.results.first?.feedDB === remote)
    }

    @Test("Should point the result to the post already stored, keeping its marks")
    func reusesStoredPost() throws {
        let existing = FeedDB(postId: "1", title: "Stored", favorite: true, read: true)
        storage.sharedModelContainer.mainContext.insert(existing)
        let remote = FeedDB(postId: "1", title: "Remote")
        let other = FeedDB(postId: "2", title: "Other")
        let sut = SearchViewModel(storage: storage, videoCatalog: VideoCatalog())
        var opened = remote.toSearchResult(relevanceScore: 3)
        opened.websiteRank = 1
        sut.results = [other.toSearchResult(), opened]

        sut.storeOpenedResult(remote)

        #expect(try storedPosts().count == 1)
        #expect(sut.results.map(\.id) == ["2", "1"])
        #expect(sut.results.last?.feedDB?.favorite == true)
        #expect(sut.results.last?.feedDB?.read == true)
        #expect(sut.results.last?.relevanceScore == 3)
        #expect(sut.results.last?.websiteRank == 1)
    }

    private func storedPosts() throws -> [FeedDB] {
        try storage.sharedModelContainer.mainContext.fetch(FetchDescriptor<FeedDB>())
    }
}
