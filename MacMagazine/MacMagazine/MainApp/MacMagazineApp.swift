import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import OnboardingLibrary
import PodcastLibrary
import SearchLibrary
import SettingsLibrary
import SwiftData
import SwiftUI
import VideosLibrary

@main
struct MacMagazineApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    init() {
        MacWindowRestoration.turnOff()
    }

    var body: some Scene {
        WindowGroup {
            EmptyView()
        }
        .commands {
            AppCommands()
        }
    }
}

struct SceneView: View {
    @State private var podcastPlayerManager = PodcastPlayerManager()
    @State var shortcutManager = ShortcutManager.shared
    @State var viewModel: MainViewModel
    @State var pushNotification: PushNotification

    @Environment(\.menuTarget) private var menuTarget

    init(
        appDelegate: AppDelegate? = nil,
        viewModel: MainViewModel? = nil
    ) {
        if let viewModel {
            self.viewModel = viewModel
            self.pushNotification = viewModel.pushNotification

        } else {
            let pushNotification = PushNotification.shared

            self.pushNotification = pushNotification
            self.viewModel = MainViewModel(pushNotification: pushNotification)
        }
    }

    var body: some View {
        content
            .onOpenURL { url in
                viewModel.openDeepLink(url)
            }
            .sheet(
                item: $viewModel.onboardingCoordinator,
                content: { coordinator in
                    OnboardingContainerView(coordinator: coordinator)
                        .environment(\.theme, viewModel.theme)
                        .presentationDetents([.large])
                        .interactiveDismissDisabled(true)
                }
            )
            .onChange(of: viewModel.sessionState.onboardingRestartToken) {
                viewModel.offersBadge.restoreDefaults()
                viewModel.tabBarPreferences.restoreDefaults()
                TextSizePreferences.shared.restoreDefaults()
                Task { await viewModel.restartOnboarding() }
            }
            .onChange(of: pushNotification.pendingNotificationURL) {
                openPendingNotification()
            }
            .onChange(of: shortcutManager.url) { _, value in
                guard let value else { return }
                shortcutManager.url = nil
                if let url = URL(string: value) {
                    viewModel.openDeepLink(url, source: "shortcut")
                }
            }
            .onChange(of: shortcutManager.tab) { _, value in
                if let value {
                    viewModel.videoPlayer.uncoverApp()
                    viewModel.tab = value
                }
            }
            .onAppear { menuTarget?.player = podcastPlayerManager }
            .onChange(of: podcastPlayerManager.isPlaying) { _, isPlaying in
                viewModel.sessionState.isPlayingPodcasts = isPlaying
            }
            .task {
                openPendingNotification()
                shortcutManager.context = viewModel.storage.sharedModelContainer.mainContext
                podcastPlayerManager.observeSessionState(viewModel.sessionState)
                viewModel.analytics.track(.appOpen)
                viewModel.analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.appLaunched.id,
                    screen: AnalyticsConstants.Screen.news.name
                ))
                await CacheMaintenance.run()
                await viewModel.initializeOnboarding()
            }
            .environment(\.theme, viewModel.theme)
    }
}

private extension SceneView {
    var content: some View {
        MainView()
            .modelContainer(viewModel.storage.sharedModelContainer)
            .environment(viewModel)
            .environment(viewModel.pushNotification)
            .environment(viewModel.settingsViewModel)
            .environment(viewModel.searchViewModel)
            .environment(podcastPlayerManager)
            .environment(\.removeAds, viewModel.settingsViewModel.removeAds)
            .environment(\.highlightPostRead, viewModel.settingsViewModel.highlightPostRead)
            .environment(\.linkedPosts, viewModel.linkedPosts)
            .environment(viewModel.sessionState)
            .environment(viewModel.videoCatalog)
            .environment(viewModel.videoPlayer)
            .environment(viewModel.offersBadge)
            .environment(viewModel.tabBarPreferences)
            .environmentObject(viewModel.analytics)
            .windowColorScheme(viewModel.settingsViewModel.colorSchema)
    }

    func openPendingNotification() {
        guard let value = pushNotification.pendingNotificationURL else { return }
        pushNotification.pendingNotificationURL = nil
        viewModel.logger.debug("pendingNotificationURL: \(value)")
        if let url = URL(string: value) {
            viewModel.openDeepLink(url, source: "push")
        }
    }
}
