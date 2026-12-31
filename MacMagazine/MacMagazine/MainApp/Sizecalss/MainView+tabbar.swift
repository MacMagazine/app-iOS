import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import SearchLibrary
import SettingsLibrary
import SwiftUI
import VideosLibrary

extension MainView {

    @ViewBuilder
    var tabContentView: some View {
        @Bindable var bindableViewModel = viewModel

        TabView(selection: $bindableViewModel.tab) {
            ForEach(viewModel.settingsViewModel.tabs, id: \.self) { tab in
                Tab(value: tab, role: .none) {
                    if tab == .search {
                        SearchView(api: viewModel.videosViewModel.searchYouTube)
                    } else {
                        NavigationStack {
                            contentView(for: tab)
                        }
                        .environment(\.newsStackID, viewModel.newsStackID)
                        .id(tab == .news ? viewModel.newsStackID : nil)
                    }
                } label: {
                    tabLabel(for: tab)
                }
                .badge(tab == .offers ? viewModel.offersBadge.newPosts : 0)
                .accessibilityLabel(tab.rawValue)
            }
        }
        .podcastMiniPlayer()
        .shrinkingTabBar(
            isEnabled: viewModel.tabBarPreferences.showsOnlyIcons && !podcastPlayerManager.hasPodcast,
            expandTrigger: [viewModel.tab, viewModel.tabReselectedTrigger]
        )
        .onVerticalBarChange { isTabBarVertical = $0 }
        .onChange(of: viewModel.tab) { _, newTab in
            viewModel.analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.tabSelected(newTab.rawValue).id,
                screen: AnalyticsConstants.Screen.news.name
            ))
        }
    }

    @ViewBuilder
    func tabLabel(for tab: AppTabs) -> some View {
        // An empty title instead of an icon-only label style, which the tab bar ignores after it is on screen.
        // A vertical bar never shows titles, but needs them to know that it can when it moves to the bottom.
        let title = viewModel.tabBarPreferences.showsOnlyIcons && !isTabBarVertical ? "" : tab.rawValue

        if tab == .search,
           let image = UIImage(
               systemName: tab.icon,
               withConfiguration: UIImage.SymbolConfiguration(weight: .heavy)
           ) {
            Label {
                Text(title)
            } icon: {
                Image(uiImage: image)
            }
        } else {
            Label(title, systemImage: tab.icon)
        }
    }

    @ViewBuilder
    func contentView(for tab: AppTabs) -> some View {
        switch tab {
        case .news: NewsView()
        case .offers: OffersView()
        case .social: SocialView()
        case .settings: SettingsView()
        case .search: SearchView(api: viewModel.videosViewModel.searchYouTube)
        case .live:
            MMWebView(
                url: "https://macmagazine.com.br/live",
                cacheKey: "macmagazine_live"
            )
            .trackScreen(
                tab.analyticsScreen?.name ?? tab.rawValue,
                previous: nil,
                analytics: viewModel.analytics
            )
        }
    }
}
