import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import SettingsLibrary
import StorageLibrary
import SwiftUI
import UIComponentsLibrary
import VideosLibrary

struct SocialView: View {
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(MainViewModel.self) private var viewModel

    @State private var favorite = false
    @State private var scrollPosition = ScrollPosition()

    var body: some View {
        socialContent
        .onChange(of: viewModel.scrollToTopTrigger) { _, newValue in
            if newValue == .social {
                withAnimation {
                    scrollPosition.scrollTo(edge: .top)
                }
                viewModel.scrollToTopTrigger = nil
            }
        }
    }

    var socialContent: some View {
        ZStack {
            (theme.main.background.color ?? Color.secondary).ignoresSafeArea()
            content
                .safeAreaBar(edge: .top) {
                    favoritesTitle
                }
        }
        .contentMargins(.top, 20, for: .scrollContent)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .navigation(shouldUseSidebar: shouldUseSidebar,
                    title: isShowingFavorites ? "Favoritos" : viewModel.social.rawValue)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                menuView
            }
            ToolbarItem(placement: .principal) {
                if !shouldUseSidebar {
                    optionsView
                }
            }
        }
    }
}

private extension SocialView {
    var isShowingFavorites: Bool {
        favorite && viewModel.social != .instagram
    }

    @ViewBuilder
    var favoritesTitle: some View {
        if isShowingFavorites && !shouldUseSidebar {
            Text("Favoritos")
                .font(.headline)
                .padding(.horizontal, 16)
                .padding(.vertical, 6)
                .glassEffect()
                .padding(.top, 8)
                .accessibilityAddTraits(.isHeader)
        }
    }

    @ViewBuilder
    var optionsView: some View {
        @Bindable var bindableViewModel = viewModel

        Picker("Seção social", selection: $bindableViewModel.social) {
            ForEach(viewModel.settingsViewModel.social, id: \.self) { option in
                Text(option.rawValue).tag(option)
            }
        }
        .pickerStyle(.segmented)
    }

    @ViewBuilder
    var content: some View {
        switch viewModel.social {
        case .videos:
            VideosView(
                viewModel: viewModel.videosViewModel,
                favorite: $favorite,
                scrollPosition: $scrollPosition
            ).transition(.opacity)
                .trackScreen(
                    viewModel.social.rawValue,
                    previous: nil,
                    analytics: viewModel.analytics
                )
        case .podcast:
            PodcastView(
                storage: viewModel.storage,
                favorite: $favorite,
                scrollPosition: $scrollPosition
            ).transition(.opacity)
                .trackScreen(
                    viewModel.social.rawValue,
                    previous: nil,
                    analytics: viewModel.analytics
                )
        case .instagram:
            MMWebView(url: "https://macmagazine.com.br/posts-instagram-app/", cacheKey: "macmagazine_instagram")
                .trackScreen(
                    viewModel.social.rawValue,
                    previous: nil,
                    analytics: viewModel.analytics
                )
        }
    }

    var menuView: some View {
        Button(action: {
            withAnimation {
                favorite.toggle()
                viewModel.analytics.track(
                    .buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.favoriteButton.id,
                        screen: viewModel.social.analyticsScreen.name
                    )
                )
            }
        }, label: {
            Image(systemName: favorite ? "star.fill" : "star")
        })
        .accessibilityLabel(favorite ? "Mostrar tudo" : "Mostrar Favoritos")
        .disabled(viewModel.social == .instagram)
    }
}

#Preview {
    SocialView()
        .environment(\.theme, ThemeColor())
        .environment(MainViewModel(
            pushNotification: PushNotification(),
            inMemory: true
        ))
}
