import Foundation
import MacMagazineLibrary
@testable import SettingsLibrary
import StorageLibrary
import Testing

@Suite("PostsVisibilityViewModel Tests")
@MainActor
struct PostsVisibilityViewModelTests {

    // MARK: - Clean All Tests

    @Test("Clean all should delete every registered model except SettingsDB")
    func cleanAllDeletesRegisteredModelsExceptSettings() async {
        // Given
        let storage = Database(models: [SettingsDB.self, CustomizationDB.self], inMemory: true)
        storage.context.insert(SettingsDB(mode: .dark))
        storage.context.insert(CustomizationDB(tabs: [.news, .settings]))
        try? storage.context.save()

        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        // When
        await viewModel.flush(cache: .cleanAll)

        // Then
        #expect(storage.fetch(SettingsDB.self).count == 1, "SettingsDB should be preserved")
        #expect(storage.fetch(CustomizationDB.self).isEmpty, "CustomizationDB should be deleted")
    }

    @Test("Clean all should delete every object of a model, not just the first")
    func cleanAllDeletesAllObjectsIndividually() async {
        // Given
        let storage = Database(models: [CustomizationDB.self], inMemory: true)
        storage.context.insert(CustomizationDB(tabs: [.news]))
        storage.context.insert(CustomizationDB(tabs: [.live]))
        storage.context.insert(CustomizationDB(tabs: [.settings]))
        try? storage.context.save()
        #expect(storage.fetch(CustomizationDB.self).count == 3)

        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: storage, models: [CustomizationDB.self])

        // When
        await viewModel.flush(cache: .cleanAll)

        // Then
        #expect(storage.fetch(CustomizationDB.self).isEmpty, "All objects should be deleted, not just the first")
    }

    @Test("Clean all should handle an empty database without error")
    func cleanAllHandlesEmptyDatabase() async {
        // Given
        let storage = Database(models: [CustomizationDB.self], inMemory: true)
        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: storage, models: [CustomizationDB.self])

        // When
        await viewModel.flush(cache: .cleanAll)

        // Then
        #expect(storage.fetch(CustomizationDB.self).isEmpty)
    }

    // MARK: - Reload Tests

    @Test("Flush should ask every list to fetch again, for both options", arguments: [Cache.cleanAll, Cache.keepFavoritesAndStatus])
    func flushResetsSessionState(cache: Cache) async {
        // Given
        let sessionState = SessionState()
        sessionState.hasFetchedFeed = true
        sessionState.hasFetchedVideos = true
        sessionState.hasFetchedPodcasts = true
        let token = sessionState.contentResetToken

        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: nil, models: [], sessionState: sessionState, clearWebCache: {})

        // When
        await viewModel.flush(cache: cache)

        // Then
        #expect(!sessionState.hasFetchedFeed)
        #expect(!sessionState.hasFetchedVideos)
        #expect(!sessionState.hasFetchedPodcasts)
        #expect(sessionState.contentResetToken != token)
    }

    @Test("Flush should clear the web content cache")
    func flushClearsWebCache() async {
        // Given
        var clearCount = 0
        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: nil, models: [], sessionState: SessionState(), clearWebCache: { clearCount += 1 })

        // When
        await viewModel.flush(cache: .keepFavoritesAndStatus)

        // Then
        #expect(clearCount == 1)
    }

    @Test("Flush should wipe the database before asking lists to reload")
    func flushWipesBeforeReloading() async {
        // Given
        let storage = Database(models: [CustomizationDB.self], inMemory: true)
        storage.context.insert(CustomizationDB(tabs: [.news]))
        try? storage.context.save()
        let sessionState = SessionState()
        let token = sessionState.contentResetToken

        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: storage, models: [CustomizationDB.self], sessionState: sessionState, clearWebCache: {})

        // When
        await viewModel.flush(cache: .cleanAll)

        // Then
        #expect(storage.fetch(CustomizationDB.self).isEmpty)
        #expect(sessionState.contentResetToken != token)
    }
}
