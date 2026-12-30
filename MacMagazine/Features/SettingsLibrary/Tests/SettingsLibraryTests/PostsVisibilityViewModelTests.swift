import Foundation
import MacMagazineLibrary
import MacMagazineUILibrary
@testable import SettingsLibrary
import StorageLibrary
import SwiftData
import Testing

@Suite("PostsVisibilityViewModel Tests")
@MainActor
struct PostsVisibilityViewModelTests {

    // MARK: - Harness

    @MainActor
    final class Harness {
        var webScopes: [WebContentScope] = []
        var pushPreferences: [PushPreference] = []
        var restoreIconCount = 0
        var authorization: PushPermissionStatus = .authorized

        var dependencies: PostsVisibilityViewModel.Dependencies {
            .init(
                clearWebData: { [self] scope in webScopes.append(scope) },
                pushAuthorization: { [self] in authorization },
                updatePushPreference: { [self] preference in pushPreferences.append(preference) },
                restoreDefaultAppIcon: { [self] in restoreIconCount += 1 }
            )
        }
    }

    private func makeSUT(
        storage: Database? = nil,
        models: [any PersistentModel.Type] = [],
        sessionState: SessionState = SessionState(),
        harness: Harness = Harness()
    ) -> PostsVisibilityViewModel {
        let viewModel = PostsVisibilityViewModel()
        viewModel.set(storage: storage, models: models, sessionState: sessionState, dependencies: harness.dependencies)
        return viewModel
    }

    // MARK: - Clear Local Tests

    @Test("Clear local should ask every list to fetch again")
    func clearLocalResetsSessionState() async {
        let sessionState = SessionState()
        sessionState.hasFetchedFeed = true
        sessionState.hasFetchedVideos = true
        sessionState.hasFetchedPodcasts = true
        let token = sessionState.contentResetToken
        let viewModel = makeSUT(sessionState: sessionState)

        await viewModel.flush(cache: .clearLocal)

        #expect(!sessionState.hasFetchedFeed)
        #expect(!sessionState.hasFetchedVideos)
        #expect(!sessionState.hasFetchedPodcasts)
        #expect(sessionState.contentResetToken != token)
    }

    @Test("Clear local should clear only the web cache, keeping cookies")
    func clearLocalClearsOnlyWebCache() async {
        let harness = Harness()
        let viewModel = makeSUT(harness: harness)

        await viewModel.flush(cache: .clearLocal)

        #expect(harness.webScopes == [.cache])
    }

    @Test("Clear local should not touch settings, customization or the onboarding")
    func clearLocalKeepsSettingsAndCustomization() async {
        let storage = Database(models: [SettingsDB.self, CustomizationDB.self], inMemory: true)
        storage.context.insert(SettingsDB(mode: .dark, postRead: false))
        storage.context.insert(CustomizationDB(tabs: [.news, .settings]))
        try? storage.context.save()
        let sessionState = SessionState()
        let onboardingToken = sessionState.onboardingRestartToken
        let harness = Harness()
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self, CustomizationDB.self],
                                sessionState: sessionState, harness: harness)

        await viewModel.flush(cache: .clearLocal)

        #expect(storage.fetch(SettingsDB.self).first?.mode == .dark)
        #expect(storage.fetch(SettingsDB.self).first?.postRead == false)
        #expect(storage.fetch(CustomizationDB.self).count == 1)
        #expect(sessionState.onboardingRestartToken == onboardingToken)
        #expect(harness.pushPreferences.isEmpty)
        #expect(harness.restoreIconCount == 0)
    }

    // MARK: - Reset Tests

    @Test("Reset should delete every registered model except SettingsDB")
    func resetDeletesRegisteredModelsExceptSettings() async {
        let storage = Database(models: [SettingsDB.self, CustomizationDB.self], inMemory: true)
        storage.context.insert(SettingsDB(mode: .dark))
        storage.context.insert(CustomizationDB(tabs: [.news, .settings]))
        try? storage.context.save()
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self, CustomizationDB.self])

        await viewModel.flush(cache: .reset)

        #expect(storage.fetch(SettingsDB.self).count == 1, "SettingsDB should be preserved")
        #expect(storage.fetch(CustomizationDB.self).isEmpty, "CustomizationDB should be deleted")
    }

    @Test("Reset should delete every object of a model, not just the first")
    func resetDeletesAllObjectsIndividually() async {
        let storage = Database(models: [CustomizationDB.self], inMemory: true)
        storage.context.insert(CustomizationDB(tabs: [.news]))
        storage.context.insert(CustomizationDB(tabs: [.live]))
        storage.context.insert(CustomizationDB(tabs: [.settings]))
        try? storage.context.save()
        #expect(storage.fetch(CustomizationDB.self).count == 3)
        let viewModel = makeSUT(storage: storage, models: [CustomizationDB.self])

        await viewModel.flush(cache: .reset)

        #expect(storage.fetch(CustomizationDB.self).isEmpty, "All objects should be deleted, not just the first")
    }

    @Test("Reset should handle an empty database without error")
    func resetHandlesEmptyDatabase() async {
        let storage = Database(models: [CustomizationDB.self], inMemory: true)
        let viewModel = makeSUT(storage: storage, models: [CustomizationDB.self])

        await viewModel.flush(cache: .reset)

        #expect(storage.fetch(CustomizationDB.self).isEmpty)
    }

    @Test("Reset should restore factory settings but keep the subscription")
    func resetRestoresSettingsKeepingSubscription() async {
        let expiration = Date(timeIntervalSince1970: 2_000_000_000)
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        storage.context.insert(SettingsDB(
            mode: .dark,
            icon: .alternative,
            notification: PushPreference.featured.rawValue,
            postRead: false,
            subscription: Subscription(isPatrao: true, expirationDate: expiration)
        ))
        try? storage.context.save()
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self])

        await viewModel.flush(cache: .reset)

        let settings = storage.fetch(SettingsDB.self)
        #expect(settings.count == 1)
        #expect(settings.first?.mode == .system)
        #expect(settings.first?.icon == .normal)
        #expect(settings.first?.postRead == true)
        #expect(settings.first?.notification == PushPreference.all.rawValue)
        #expect(settings.first?.subscription.isPatrao == true)
        #expect(settings.first?.subscription.expirationDate == expiration)
    }

    @Test("Reset should create default settings when none exist")
    func resetCreatesSettingsWhenMissing() async {
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self])

        await viewModel.flush(cache: .reset)

        #expect(storage.fetch(SettingsDB.self).first?.notification == PushPreference.all.rawValue)
    }

    @Test("Reset should subscribe to all posts when notifications are allowed")
    func resetSubscribesToAllWhenAuthorized() async {
        let harness = Harness()
        harness.authorization = .authorized
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self], harness: harness)

        await viewModel.flush(cache: .reset)

        #expect(harness.pushPreferences == [.all])
        #expect(storage.fetch(SettingsDB.self).first?.notification == PushPreference.all.rawValue)
    }

    @Test("Reset should subscribe to all posts when permission was never asked")
    func resetSubscribesToAllWhenNotDetermined() async {
        let harness = Harness()
        harness.authorization = .notDetermined
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self], harness: harness)

        await viewModel.flush(cache: .reset)

        #expect(harness.pushPreferences == [.all])
    }

    @Test("Reset should choose none when notifications are denied")
    func resetChoosesNoneWhenDenied() async {
        let harness = Harness()
        harness.authorization = .denied
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self], harness: harness)

        await viewModel.flush(cache: .reset)

        #expect(harness.pushPreferences == [.none])
        #expect(storage.fetch(SettingsDB.self).first?.notification == PushPreference.none.rawValue)
    }

    @Test("Reset should clear cookies and every web data type")
    func resetClearsAllWebData() async {
        let harness = Harness()
        let viewModel = makeSUT(harness: harness)

        await viewModel.flush(cache: .reset)

        #expect(harness.webScopes == [.everything])
    }

    @Test("Reset should put an alternative app icon back to the default")
    func resetRestoresAlternativeIcon() async {
        let harness = Harness()
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        storage.context.insert(SettingsDB(icon: .alternative))
        try? storage.context.save()
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self], harness: harness)

        await viewModel.flush(cache: .reset)

        #expect(harness.restoreIconCount == 1)
    }

    @Test("Reset should not touch the app icon when it is already the default, to avoid the system alert")
    func resetKeepsDefaultIcon() async {
        let harness = Harness()
        let storage = Database(models: [SettingsDB.self], inMemory: true)
        storage.context.insert(SettingsDB(icon: .normal))
        try? storage.context.save()
        let viewModel = makeSUT(storage: storage, models: [SettingsDB.self], harness: harness)

        await viewModel.flush(cache: .reset)

        #expect(harness.restoreIconCount == 0)
    }

    @Test("Reset should ask lists to fetch again and the onboarding to start over")
    func resetRequestsReloadAndOnboarding() async {
        let sessionState = SessionState()
        sessionState.hasFetchedFeed = true
        let contentToken = sessionState.contentResetToken
        let onboardingToken = sessionState.onboardingRestartToken
        let viewModel = makeSUT(sessionState: sessionState)

        await viewModel.flush(cache: .reset)

        #expect(!sessionState.hasFetchedFeed)
        #expect(sessionState.contentResetToken != contentToken)
        #expect(sessionState.onboardingRestartToken != onboardingToken)
    }
}
