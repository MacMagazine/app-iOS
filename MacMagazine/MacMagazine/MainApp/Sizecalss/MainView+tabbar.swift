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
            }
        }
        .podcastMiniPlayer()
        .onChange(of: viewModel.tab) { _, newTab in
            if newTab == .search {
                viewModel.searchViewModel.shouldFocusSearchField = true
            }
            viewModel.analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.tabSelected(newTab.rawValue).id,
                screen: AnalyticsConstants.Screen.news.name
            ))
        }
    }

    @ViewBuilder
    func tabLabel(for tab: AppTabs) -> some View {
        if tab == .search,
           let image = UIImage(
               systemName: tab.icon,
               withConfiguration: UIImage.SymbolConfiguration(weight: .heavy)
           ) {
            Label {
                Text(tab.rawValue)
            } icon: {
                Image(uiImage: image)
            }
        } else {
            Label(tab.rawValue, systemImage: tab.icon)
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
