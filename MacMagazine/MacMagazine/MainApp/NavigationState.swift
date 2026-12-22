import MacMagazineLibrary
import SettingsLibrary
import SwiftUI

@Observable
class NavigationState {
    var selectedItem: any CaseIterable & Equatable = AppTabs.news
    var navigationPath = NavigationPath()
    var previousItemBeforeSearch: (any CaseIterable & Equatable)?

    func navigate(to item: any CaseIterable & Equatable) {
        selectedItem = item
        navigationPath = NavigationPath()
    }

    func navigate(
        from old: UserInterfaceSizeClass?,
        to new: UserInterfaceSizeClass?,
        viewModel: MainViewModel
    ) {
        switch new {
        case .regular: // tabbar -> sidebar
            switch selectedItem {
            case AppTabs.social: selectedItem = viewModel.social
            case AppTabs.news: selectedItem = viewModel.news
            case AppTabs.offers: selectedItem = viewModel.offers
            default: break
            }

        case .compact: // sidebar -> tabbar
            switch selectedItem {
            case is Social:
                selectedItem = AppTabs.social
                viewModel.tab = .social

            case is OffersSection:
                selectedItem = AppTabs.offers
                viewModel.tab = .offers

            case is News:
                selectedItem = AppTabs.news
                viewModel.tab = .news

            default:
                if let tab = selectedItem as? AppTabs {
                    viewModel.tab = tab
                }
            }

        default: break
        }
    }
}
