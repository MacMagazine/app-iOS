import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import NewsLibrary
import SwiftUI
import UIComponentsLibrary

struct OffersView: View {
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(MainViewModel.self) private var viewModel

    @State private var favorite = false
    @State private var scrollPosition = ScrollPosition()

    var body: some View {
        ZStack(alignment: .top) {
            (theme.main.background.color ?? Color.secondary).ignoresSafeArea()
            NewsLibrary.NewsView(
                storage: viewModel.storage,
                favorite: $favorite,
                category: .constant(.offers),
                filters: EmptyView(),
                scrollPosition: $scrollPosition
            )
            .contentMargins(.top, 20, for: .scrollContent)
        }
        .toolbar(type: shouldUseSidebar ? .compact : .normal,
                 title: AppTabs.offers.rawValue,
                 menu: favoriteButton,
                 options: EmptyView())
        .trackScreen(
            AnalyticsConstants.Screen.offers.name,
            previous: nil,
            analytics: viewModel.analytics
        )
    }
}

private extension OffersView {
    var favoriteButton: some View {
        Button(action: {
            withAnimation {
                favorite.toggle()
            }
        }, label: {
            Image(systemName: "star\(favorite ? ".fill" : "")")
        })
        .accessibilityLabel(favorite ? "Mostrar tudo" : "Mostrar Favoritos")
        .minimumTouchTarget()
    }
}
