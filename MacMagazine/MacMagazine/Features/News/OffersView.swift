import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import NewsLibrary
import SwiftUI
import UIComponentsLibrary

enum OffersSection: String, CaseIterable {
    case posts = "Posts"
    case feed = "Feed"

    /// Title of the screen that lists it.
    var title: String {
        self == .posts ? AppTabs.offers.rawValue : rawValue
    }

    var icon: String {
        switch self {
        case .posts: "tag"
        case .feed: "dot.radiowaves.up.forward"
        }
    }
}

struct OffersView: View {
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(MainViewModel.self) private var viewModel

    @State private var favorite = false
    @State private var scrollPosition = ScrollPosition()
    @State private var highlightsScrollPosition = ScrollPosition()
    @State private var feedScrollPosition = ScrollPosition()
    @State private var feedViewModel = OfferFeedViewModel()

    var body: some View {
        ZStack(alignment: .top) {
            (theme.main.background.color ?? Color.secondary).ignoresSafeArea()
            content
                .contentMargins(.top, 20, for: .scrollContent)
                .macContentMargins()
                .favoritesTitle(isVisible: isShowingFavorites)
        }
        .navigation(shouldUseSidebar: shouldUseSidebar,
                    title: viewModel.offers.title)
        .toolbar {
            ToolbarItem(placement: .principal) {
                if !shouldUseSidebar {
                    sectionPicker
                }
            }
            ToolbarItem(placement: .primaryAction) {
                favoriteButton
            }
        }
        .favoritesFilterCommand(isOn: favorite, isAvailable: viewModel.offers == .posts) { toggleFavorites() }
        .trackScreen(
            AnalyticsConstants.Screen.offers.name,
            previous: nil,
            analytics: viewModel.analytics
        )
    }
}

private extension OffersView {
    var isShowingFavorites: Bool {
        favorite && viewModel.offers == .posts
    }

    @ViewBuilder
    var content: some View {
        switch viewModel.offers {
        case .posts:
            NewsLibrary.NewsView(
                storage: viewModel.storage,
                favorite: $favorite,
                category: .constant(.offers),
                filters: EmptyView(),
                scrollPosition: $scrollPosition,
                highlightsScrollPosition: $highlightsScrollPosition
            )
        case .feed:
            OfferFeedView(
                viewModel: feedViewModel,
                scrollPosition: $feedScrollPosition
            )
        }
    }

    @ViewBuilder
    var sectionPicker: some View {
        @Bindable var bindableViewModel = viewModel

        Picker("Seção de ofertas", selection: $bindableViewModel.offers) {
            ForEach(OffersSection.allCases, id: \.self) { option in
                Text(option.rawValue).tag(option)
            }
        }
        .pickerStyle(.segmented)
    }

    var favoriteButton: some View {
        Button(action: toggleFavorites, label: {
            Image(systemName: "star\(favorite ? ".fill" : "")")
        })
        .accessibilityLabel(favorite ? "Mostrar tudo" : "Mostrar Favoritos")
        .tooltip(favorite ? "Ocultar Favoritos" : "Mostrar Favoritos")
        .disabled(viewModel.offers == .feed)
    }

    func toggleFavorites() {
        withAnimation {
            favorite.toggle()
        }
    }
}
