import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import SearchLibrary
import SettingsLibrary
import SwiftUI
import UIComponentsLibrary
import VideosLibrary

extension MainView {
    var sideBarContentView: some View {
        @Bindable var searchViewModel = viewModel.searchViewModel

        return NavigationSplitView(columnVisibility: $splitViewVisibility) {
            sidebar
                .searchable(
                    text: $searchViewModel.searchText,
                    prompt: "Buscar notícias, vídeos e podcasts"
                )
                .searchFocused($isSidebarSearchFocused)
                .onSubmit(of: .search) {
                    viewModel.searchViewModel.performSearch(debounce: false)
                }
                .onChange(of: isSidebarSearchFocused) { _, isFocused in
                    if isFocused { navigateToSearch() }
                }
                .macSidebarWidth()
        } detail: {
            animateContentStackView(for: navigationState.selectedItem)
                .environment(\.isSidebarVisible, isSidebarVisible)
                .podcastMiniPlayer()
        }
        .navigationSplitViewStyle(.balanced)
    }

    var sidebar: some View {
        List(selection: Binding(
            get: { id(for: navigationState.selectedItem) },
            set: { _ in }
        )) {
            ForEach(viewModel.settingsViewModel.tabs, id: \.self) { tab in
                switch tab {
                case .news: news(tab: tab).id(id(for: tab))
                case .offers: offers(tab: tab).id(id(for: tab))
                case .social: social(tab: tab).id(id(for: tab))
                default: EmptyView()
                }
            }
        }
        .macSidebarDensity()
        .navigationTitle("MacMagazine")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarSpacer(.flexible, placement: .bottomBar)

            ToolbarItem(placement: .bottomBar) {
                Button(action: openSettings,
                       label: {
                    Image(systemName: AppTabs.settings.icon)
                })
                .tooltip(AppTabs.settings.rawValue)
                .accessibilityLabel(AppTabs.settings.rawValue)
            }
        }
    }
}

@MainActor
private enum SidebarMetrics {
    static let isOnMac = ProcessInfo.processInfo.isiOSAppOnMac
    static let macRowHeight: CGFloat = 41.5
    static let macWidth: CGFloat = 360
    static let selectionRadius: CGFloat = isOnMac ? 10 : 18
}

private extension View {
    /// Rows as close together as in the apps that come with macOS, since there is no touch on a Mac.
    @ViewBuilder
    func macSidebarDensity() -> some View {
        if SidebarMetrics.isOnMac {
            environment(\.defaultMinListRowHeight, SidebarMetrics.macRowHeight)
                .listSectionSpacing(.compact)
        } else {
            self
        }
    }

    @ViewBuilder
    func macSidebarRow() -> some View {
        if SidebarMetrics.isOnMac {
            listRowInsets(EdgeInsets(top: 0, leading: 26, bottom: 0, trailing: 8))
        } else {
            padding(.leading)
        }
    }

    @ViewBuilder
    func macSidebarIcon(_ color: Color?) -> some View {
        if SidebarMetrics.isOnMac, let color {
            foregroundStyle(color)
        } else {
            self
        }
    }

    /// Leaves room for the title next to the window buttons, which sit over the sidebar on a Mac.
    @ViewBuilder
    func macSidebarWidth() -> some View {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            navigationSplitViewColumnWidth(SidebarMetrics.macWidth)
        } else {
            self
        }
    }
}

private extension MainView {
    func social(tab: AppTabs) -> some View {
        Section {
            ForEach(viewModel.settingsViewModel.social, id: \.self) { option in
                show(destination: option, title: option.rawValue, icon: option.icon)
                    .macSidebarRow()
            }
        } header: {
            Text(tab.rawValue)
        }
    }
}

private extension MainView {
    func news(tab: AppTabs) -> some View {
        Section {
            ForEach(viewModel.settingsViewModel.news, id: \.self) { option in
                show(destination: option, title: option.rawValue, icon: option.icon)
                    .macSidebarRow()
            }
        } header: {
            Text(tab.rawValue)
        }
    }
}

private extension MainView {
    func offers(tab: AppTabs) -> some View {
        Section {
            ForEach(OffersSection.allCases, id: \.self) { option in
                show(
                    destination: option,
                    title: option.rawValue,
                    icon: option.icon,
                    badge: option == .posts ? viewModel.offersBadge.newPosts : 0
                )
                    .macSidebarRow()
            }
        } header: {
            Text(tab.rawValue)
        }
    }
}

private extension MainView {
    func show(
        destination: any CaseIterable & Equatable,
        title: String,
        icon: String,
        badge: Int = 0
    ) -> some View {
        let isSelected = areEqual(navigationState.selectedItem, destination)

        return Button {
            process(destination)
        } label: {
            Label {
                Text(title).fontWeight(SidebarMetrics.isOnMac && isSelected ? .semibold : nil)
            } icon: {
                Image(systemName: icon).macSidebarIcon(theme.button.primary.color)
            }
        }
        .badge(badge)
        .listRowBackground(
            RoundedRectangle(cornerRadius: SidebarMetrics.selectionRadius)
                .fill(
                    isSelected ? Color.accentColor.opacity(0.2) : Color.clear
                )
        )
    }
}

private extension MainView {
    @ViewBuilder
    func animateContentStackView(for item: any CaseIterable & Equatable) -> some View {
        if areEqual(item, AppTabs.search) {
            SearchView(api: viewModel.videosViewModel.searchYouTube)
        } else {
            NavigationStack(path: Binding(
                get: { navigationState.navigationPath },
                set: { navigationState.navigationPath = $0 }
            )) {
                contentView(for: navigationState.selectedItem)
            }
            .environment(\.newsStackID, viewModel.newsStackID)
            .id(viewModel.newsStackID)
        }
    }

    @ViewBuilder
    func contentView(for item: any CaseIterable & Equatable) -> some View {
        switch item {
        case AppTabs.news: NewsView()
        case AppTabs.offers, is OffersSection: OffersView()
        case AppTabs.social: SocialView()
        case AppTabs.settings: SettingsView()
        case AppTabs.search: SearchView(api: viewModel.videosViewModel.searchYouTube)
        case AppTabs.live: MMWebView(url: "https://macmagazine.com.br/live", cacheKey: "macmagazine_live")
        case Social.videos: SocialView()
        case Social.podcast: SocialView()
        case Social.instagram: SocialView()
        case News.all: NewsView()
        case News.news: NewsView()
        case News.highlights: NewsView()
        case News.appletv: NewsView()
        case News.reviews: NewsView()
        case News.rumors: NewsView()
        case News.tutoriais: NewsView()
        default:
            ContentUnavailableView(
                "Página em construção",
                systemImage: "square.and.arrow.down.badge.xmark",
                description: Text("Conteúdo ainda em desenvolvimento e estará disponível em breve.")
            )
        }
    }
}

private extension MainView {
    func openSettings() {
        if ProcessInfo.processInfo.isiOSAppOnMac {
            SettingsWindow.open()
        } else {
            process(AppTabs.settings)
        }
    }

    func navigateToSearch() {
        guard !areEqual(navigationState.selectedItem, AppTabs.search) else { return }
        navigationState.navigate(to: AppTabs.search)
    }

}

extension MainView {
    func process(_ destination: any CaseIterable & Equatable) {
        viewModel.openedPost = nil
        viewModel.analytics.track(.buttonTap(
            buttonId: AnalyticsConstants.ButtonID.sidebarItemSelected(id(for: destination)).id,
            screen: AnalyticsConstants.Screen.news.name
        ))
        switch destination {
        case Social.videos: viewModel.social = .videos
        case Social.podcast: viewModel.social = .podcast
        case Social.instagram: viewModel.social = .instagram
        case News.all: viewModel.news = .all
        case News.news: viewModel.news = .news
        case News.highlights: viewModel.news = .highlights
        case News.appletv: viewModel.news = .appletv
        case News.reviews: viewModel.news = .reviews
        case News.rumors: viewModel.news = .rumors
        case News.tutoriais: viewModel.news = .tutoriais
        case OffersSection.posts: viewModel.offers = .posts
        case OffersSection.feed: viewModel.offers = .feed
        default: break
        }
        isSidebarSearchFocused = false
        navigationState.navigate(to: destination)
    }

    func id(for destination: any CaseIterable & Equatable) -> String {
        switch destination {
        case is Social: (destination as? Social)?.rawValue ?? UUID().uuidString
        case is News: (destination as? News)?.rawValue ?? UUID().uuidString
        case is OffersSection: (destination as? OffersSection)?.rawValue ?? UUID().uuidString
        case is AppTabs: (destination as? AppTabs)?.rawValue ?? UUID().uuidString
        default: UUID().uuidString
        }
    }
}
