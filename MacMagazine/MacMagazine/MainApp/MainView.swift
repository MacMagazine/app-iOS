import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import SearchLibrary
import SettingsLibrary
import SwiftUI
import UIComponentsLibrary

struct MainView: View {
    private enum LayoutType: String {
        case sidebar
        case tabbar
    }

    @State var navigationState = NavigationState()

    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.iPad) private var iPad
    @Environment(\.theme) var theme: ThemeColor
    @Environment(\.macWindowState) private var macWindowState
    @Environment(MainViewModel.self) var viewModel
    @Environment(PodcastPlayerManager.self) var podcastPlayerManager

    @Environment(\.menuTarget) private var menuTarget

    @FocusState var isSidebarSearchFocused: Bool
    @State var splitViewVisibility: NavigationSplitViewVisibility = .all

    @State var isTabBarVertical = false
    @State private var currentlayout: LayoutType = .tabbar

    var body: some View {
        @Bindable var bindableViewModel = viewModel

        content
            .tint(theme.tertiary.background.color)
            .id(currentlayout.rawValue)
            .background {
                OffersBadgeObserver(isShowingOffers: isShowingOffers)
            }

            .onChange(of: horizontalSizeClass) { old, new in
                if iPad && viewModel.sessionState.notPlaying {
                    currentlayout = shouldUseSidebar ? .sidebar : .tabbar
                    navigationState.navigate(
                        from: old,
                        to: new,
                        viewModel: viewModel
                    )
                }
            }

            .onChange(of: isSidebarOnScreen, initial: true) { _, isOnScreen in
                macWindowState?.buttonsShareRow = isOnScreen
            }

            .onChange(of: currentlayout == .sidebar ? isSidebarVisible : nil, initial: true) { _, isVisible in
                menuTarget?.isSidebarVisible = isVisible
            }

            .onChange(of: currentSection, initial: true) { _, section in
                menuTarget?.selectedSection = section
            }

            .onChange(of: playerSection) {
                viewModel.sessionState.isPlayingVideos = false
            }

            .onChange(of: viewModel.openedPost) { _, value in
                if value != nil, currentlayout == .sidebar, !(navigationState.selectedItem is News) {
                    navigationState.navigate(to: viewModel.news)
                }
            }

            .onAppear {
                connectMenu()
                currentlayout = shouldUseSidebar ? .sidebar : .tabbar
                viewModel.settingsViewModel.updateTabs(currentTab: $bindableViewModel.tab)
                viewModel.pushNotification.resetBadge()

                if currentlayout == .sidebar {
                    switch viewModel.tab {
                    case .social:
                        navigationState.selectedItem = viewModel.social
                    case .news:
                        navigationState.selectedItem = viewModel.news
                    case .offers:
                        navigationState.selectedItem = viewModel.offers
                    default:
                        navigationState.selectedItem = viewModel.tab
                    }
                }
            }

            .task {
                await viewModel.searchViewModel.loadTrending()
            }
    }

    var isSidebarVisible: Bool {
        splitViewVisibility == .all || splitViewVisibility == .doubleColumn
    }

    private var isSidebarOnScreen: Bool {
        currentlayout == .sidebar && isSidebarVisible
    }

    /// Leaving this section removes the screen that has the video player, which then never tells that
    /// its video stopped, and podcasts are kept paused while a video is playing.
    private var playerSection: String {
        currentlayout == .sidebar ? id(for: navigationState.selectedItem) : viewModel.social.rawValue
    }

    private var currentSection: String {
        guard currentlayout == .tabbar else { return id(for: navigationState.selectedItem) }
        return switch viewModel.tab {
        case .news: viewModel.news.rawValue
        case .offers: viewModel.offers.rawValue
        case .social: viewModel.social.rawValue
        default: viewModel.tab.rawValue
        }
    }

    // MARK: - Menu bar

    private func connectMenu() {
        menuTarget?.navigate = navigateFromMenu
        menuTarget?.toggleSidebar = {
            withAnimation { splitViewVisibility = isSidebarVisible ? .detailOnly : .all }
        }
        menuTarget?.search = {
            guard currentlayout == .sidebar else {
                viewModel.tab = .search
                viewModel.searchViewModel.shouldFocusSearchField = true
                return
            }
            splitViewVisibility = .all
            isSidebarSearchFocused = true
        }
    }

    private func navigateFromMenu(to destination: any CaseIterable & Equatable) {
        process(destination)
        guard currentlayout == .tabbar else { return }
        switch destination {
        case is News: viewModel.tab = .news
        case is OffersSection: viewModel.tab = .offers
        case is Social: viewModel.tab = .social
        case let tab as AppTabs: viewModel.tab = tab
        default: break
        }
    }

    private var isShowingOffers: Bool {
        switch currentlayout {
        case .sidebar: navigationState.selectedItem as? OffersSection == .posts
        case .tabbar: viewModel.tab == .offers
        }
    }

    // MARK: - Layout root

    @ViewBuilder
    var content: some View {
        if currentlayout == .sidebar {
            sideBarContentView
        } else {
            tabContentView
        }
    }
}

#if DEBUG
#Preview {
    let viewModel = MainViewModel(
        pushNotification: PushNotification(),
        inMemory: true
    )

    MainView()
        .environment(\.theme, ThemeColor())
        .environment(viewModel)
        .environment(viewModel.offersBadge)
        .environment(viewModel.tabBarPreferences)
}
#endif
