import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import SearchLibrary
import SettingsLibrary
import SwiftUI

extension MainView {

    @ViewBuilder
    var tabContentView: some View {
        @Bindable var bindableViewModel = viewModel

        TabView(selection: $bindableViewModel.tab) {
            ForEach(viewModel.settingsViewModel.tabs, id: \.self) { tab in
                Tab(value: tab, role: .none) {
                    if tab == .search {
                        SearchView()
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
        .onChange(of: viewModel.settingsViewModel.tabs) {
            tabIconsVersion += 1
        }
        .onChange(of: viewModel.tab) { oldTab, newTab in
            viewModel.analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.tabSelected(newTab.rawValue).id,
                screen: oldTab.rawValue
            ))
        }
    }

    @ViewBuilder
    func tabLabel(for tab: AppTabs) -> some View {
        // An empty title instead of an icon-only label style, which the tab bar ignores after it is on screen.
        // A vertical bar never shows titles, but needs them to know that it can when it moves to the bottom.
        let title = viewModel.tabBarPreferences.showsOnlyIcons && !isTabBarVertical ? "" : tab.rawValue

        Label {
            Text(title)
        } icon: {
            tabIcon(for: tab)
        }
    }

    private func tabIcon(for tab: AppTabs) -> Image {
        // After a reorder, the tab bar may keep the icon of the tab that was in the same place before. Only a new
        // image on a later update replaces it.
        _ = tabIconsVersion
        let isSearch = tab == .search
        guard let image = UIImage(
            systemName: isSearch ? tab.icon : "\(tab.icon).fill",
            withConfiguration: UIImage.SymbolConfiguration(weight: isSearch ? .heavy : .regular)
        ) else {
            return Image(systemName: tab.icon)
        }
        return Image(uiImage: image)
    }

    @ViewBuilder
    func contentView(for tab: AppTabs) -> some View {
        switch tab {
        case .news: NewsView()
        case .offers: OffersView()
        case .social: SocialView()
        case .settings: SettingsView()
        case .search: SearchView()
        case .live:
            MMWebView(
                url: "https://macmagazine.com.br/live",
                cacheKey: "macmagazine_live"
            )
            .trackScreen(
                tab.analyticsScreen?.name ?? tab.rawValue,
                analytics: viewModel.analytics
            )
        }
    }
}
