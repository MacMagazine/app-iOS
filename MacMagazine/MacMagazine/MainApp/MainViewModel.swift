import AnalyticsLibrary
import FeedLibrary
import LoggerLibrary
import MacMagazineLibrary
import NewsLibrary
import OnboardingLibrary
import SearchLibrary
import SettingsLibrary
import StorageLibrary
import SwiftData
import SwiftUI
import VideosLibrary
import YouTubeLibrary

@MainActor
@Observable
class MainViewModel {
    var videosViewModel: VideosViewModel
    var settingsViewModel: SettingsViewModel
    var tab: AppTabs {
        didSet {
            if oldValue == tab {
                tabReselectedTrigger = tab
            }
            if oldValue == previousTab {
                scrollToTopTrigger = tab
            }
            previousTab = tab
        }
    }
    private var previousTab: AppTabs?

    var social: Social
    var news: News
    var offers = OffersSection.posts
    var scrollToTopTrigger: AppTabs?
    var tabReselectedTrigger: AppTabs?
    var onboardingCoordinator: OnboardingCoordinator?
    var openedPost: OpenedPost?

    /// Identity of the news navigation stack. Changing it closes everything opened in the stack.
    private(set) var newsStackID = UUID()
    @ObservationIgnored var dismissPresentedScreens: (() -> Void)?

    let analytics = AnalyticsManager()
    let pushNotification: PushNotification
    let sessionState = SessionState()
    let offersBadge = OffersBadge()
    let storage: Database
    let theme = ThemeColor()
    let logger: LoggerProtocol?

    @ObservationIgnored
    private lazy var _searchViewModel = SearchViewModel(storage: storage)
    var searchViewModel: SearchViewModel { _searchViewModel }

    @ObservationIgnored
    private lazy var _linkedPosts = LinkedPostManager(storage: storage, analytics: analytics)
    var linkedPosts: LinkedPostManager { _linkedPosts }

    let models: [any PersistentModel.Type]
    private let favoritesSync: FavoritesSync

    init(
        pushNotification: PushNotification,
        logger: LoggerProtocol? = nil,
        inMemory: Bool = false
    ) {
        self.pushNotification = pushNotification

        self.logger = logger ?? Logger(category: "MacMagazineV5")

        self.models = [
            FeedDB.self,
            PodcastDB.self,
            VideoDB.self,
            SettingsDB.self,
            CustomizationDB.self,
            RecentSearchDB.self
        ]

        self.storage = Database(
            models: models,
            appGroupID: inMemory ? nil : "group.com.brit.macmagazine.data",
            cloudKitDatabase: .automatic,
            inMemory: inMemory
        )

        self.favoritesSync = FavoritesSync(storage: self.storage)

        let settingsViewModel = SettingsViewModel(storage: self.storage, models: models)
        self.settingsViewModel = settingsViewModel

        let videosViewModel = VideosViewModel(storage: self.storage)
        self.videosViewModel = videosViewModel

        self.tab = settingsViewModel.tabs.first ?? .news
        self.scrollToTopTrigger = settingsViewModel.tabs.first
        self.social = settingsViewModel.social.first ?? .videos
        self.news = settingsViewModel.filter ?? settingsViewModel.news.first ?? .all

        // Observe storage status changes
        observeStorageStatus()
        favoritesSync.start()
    }
}

// MARK: - Deep Link -

extension MainViewModel {
    func openDeepLink(_ url: URL, source: String = "widget") {
        if tab != .news {
            tab = .news
        }
        if !showOnboarding {
            dismissPresentedScreens?()
        }
        if openedPost != nil {
            // Replacing the post in place would keep the posts opened from its links on top of the new one.
            newsStackID = UUID()
        }
        openedPost = OpenedPost(url: url)
        analytics.track(.buttonTap(
            buttonId: AnalyticsConstants.ButtonID.deepLinkOpened(source).id,
            screen: AnalyticsConstants.Screen.deepLinkDetail.name
        ))
    }
}

// MARK: - Onboarding -

extension MainViewModel {
    var showOnboarding: Bool { onboardingCoordinator != nil }

    func initializeOnboarding() async {
        guard let coordinator = await OnboardingCoordinator.createIfNeeded(
            analytics: analytics,
            pushNotification: pushNotification
        ) else {
            onboardingCoordinator = nil
            return
        }

        coordinator.onComplete = { [weak self] in
            self?.onboardingCoordinator = nil
        }

        onboardingCoordinator = coordinator
    }

    func restartOnboarding() async {
        OnboardingCoordinator.resetOnboarding()
        await initializeOnboarding()
    }
}

extension MainViewModel {
    private func observeStorageStatus() {
        func track() {
            withObservationTracking {
                _ = storage.status
            } onChange: {
                Task { @MainActor in
                    switch self.storage.status {
                    case let .done(type):
                        if type == .imported {
                            self.deduplicate()
                            self.favoritesSync.sendIfNeeded()
                            await self.settingsViewModel.syncNotificationPreference()
                        }
                    default: break
                    }
                    track()
                }
            }
        }
        track()
    }

    func deduplicate() {
        models.forEach {
            ($0 as? any ModelDuplicable.Type)?.deduplicate(using: storage.sharedModelContainer.mainContext)
        }
    }
}

extension News {
    var toNewsCategory: NewsCategory {
        switch self {
        case .all: .all
        case .news: .news
        case .highlights: .highlights
        case .appletv: .appletv
        case .reviews: .reviews
        case .rumors: .rumors
        case .tutoriais: .tutorials
        }
    }
}
