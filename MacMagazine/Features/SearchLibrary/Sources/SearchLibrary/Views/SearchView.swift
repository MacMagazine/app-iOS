import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import PodcastLibrary
import StorageLibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary
import UIKit
import VideosLibrary
import YouTubeLibrary

public struct SearchView: View {
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(PodcastPlayerManager.self) private var podcastPlayerManager
    @Environment(SearchViewModel.self) private var viewModel
    @Environment(SessionState.self) private var sessionState
    @Environment(\.shouldUseSidebar) private var shouldUseSidebar
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var analytics: AnalyticsManager

    @State private var cardWidth = CGFloat.zero
    @State private var selectedTitle: String?
    @State private var selectedLink: String?
    @State private var showingWebView = false
    @State private var action: YouTubePlayerAction = .idle

    @Bindable private var api: YouTubeAPI

    public init(
        api: YouTubeAPI
    ) {
        self.api = api
    }

    public var body: some View {
        @Bindable var viewModel = viewModel

        NavigationStack {
            content
                .background {
                    (theme.main.background.color ?? Color.secondary).ignoresSafeArea()
                }
                .navigationTitle("Busca")
                .navigationBarTitleDisplayMode(.large)
                .trackScreen(
                    AnalyticsConstants.Screen.search.name,
                    previous: nil,
                    analytics: analytics
                )
                .onChange(of: viewModel.searchText) {
                    viewModel.performSearch()
                }
                .onChange(of: viewModel.status) { _, newStatus in
                    trackSearchCompletion(newStatus)
                    announceSearchStatus(newStatus)
                }
                .navigationDestination(isPresented: $showingWebView) {
                    details
                }
                .player(api: api, action: $action)
                .optionalCaptions()
                .reliableVideoOpening(api: api)
                .onChange(of: api.selectedVideo) { _, value in
                    sessionState.isPlayingVideos = (value != nil)
                    trackVideo(value)
                }
                .onChange(of: sessionState.isPlayingPodcasts) { _, value in
                    if value {
                        api.selectedVideo = nil
                    }
                }
                .if(!shouldUseSidebar) { view in
                    view.searchable(
                        text: $viewModel.searchText,
                        prompt: "Buscar notícias, podcasts e vídeos"
                    )
                    .searchPresentationToolbarBehavior(.avoidHidingContent)
                }
        }
    }
}

// MARK: - Content

private extension SearchView {

    @ViewBuilder
    var content: some View {
        switch viewModel.status {
        case .idle:
            idleContent
        case .searching:
            searchingContent
        case .localResults, .done:
            resultsContent
        case let .error(reason):
            errorContent(reason: reason)
        }
    }

    @ViewBuilder
    var idleContent: some View {
        if viewModel.recentSearches.isEmpty {
            ContentUnavailableView(
                "Busca",
                systemImage: "magnifyingglass",
                description: Text("Buscar notícias, podcasts e vídeos")
            )
        } else {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    RecentSearchesView(
                        searches: viewModel.recentSearches,
                        onSelect: {
                            analytics.track(.buttonTap(
                                buttonId: AnalyticsConstants.ButtonID.recentSearchTapped.id,
                                screen: AnalyticsConstants.Screen.search.name
                            ))
                            viewModel.selectRecentSearch($0)
                        },
                        onClear: {
                            analytics.track(.buttonTap(
                                buttonId: AnalyticsConstants.ButtonID.recentSearchCleared.id,
                                screen: AnalyticsConstants.Screen.search.name
                            ))
                            viewModel.clearRecentSearches()
                        },
                        onRemove: {
                            analytics.track(.buttonTap(
                                buttonId: AnalyticsConstants.ButtonID.recentSearchRemoved.id,
                                screen: AnalyticsConstants.Screen.search.name
                            ))
                            viewModel.removeRecentSearch($0)
                        }
                    )
                }
                .padding(.top)
            }
        }
    }

    var searchingContent: some View {
        VStack {
            if viewModel.results.isEmpty {
                ProgressView("Buscando...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                resultsList
            }
        }
    }

    @ViewBuilder
    var resultsContent: some View {
        if viewModel.results.isEmpty {
            ContentUnavailableView(
                "Sem resultados para \"\(viewModel.searchText)\".",
                systemImage: "magnifyingglass",
                description: Text("Tente uma nova busca, por favor.")
            )
        } else {
            resultsList
        }
    }

    var resultsList: some View {
        ScrollView {
            VStack(spacing: 20) {
                if viewModel.status == .localResults {
                    ProgressView()
                        .padding(.top, 8)
                }

                LazyVGrid(
                    columns: Array(repeating: grid, count: density.columns),
                    spacing: 20
                ) {
                    SearchResultsList(
                        results: viewModel.results,
                        onSelectNews: { handleNewsSelection($0) },
                        onSelectPodcast: { handlePodcastSelection($0) },
                        selectedVideo: $api.selectedVideo,
                        onSelectLink: { handleLinkSelection($0) }
                    )
                }
                .padding(.horizontal)
            }
        }
        .contentWidth { value in
            cardWidth = value
        }
    }

    func errorContent(reason: String) -> some View {
        ContentUnavailableView(
            "Nenhum conteúdo encontrado",
            systemImage: "exclamationmark.triangle",
            description: Text(reason)
        )
    }
}

// MARK: - Properties

private extension SearchView {
    var grid: GridItem {
        GridItem(.adaptive(minimum: 280), spacing: 20, alignment: .top)
    }

    var density: CardDensity {
        .density(using: cardWidth)
    }
}

// MARK: - Navigation

private extension SearchView {
    func handleNewsSelection(_ feed: FeedDB) {
        analytics.track(.itemSelected(
            itemId: feed.postId,
            itemType: "news",
            position: viewModel.results.firstIndex(where: { $0.id == feed.postId }) ?? 0
        ))
        selectedTitle = feed.title
        selectedLink = feed.link
        showingWebView = true
    }

    func handlePodcastSelection(_ podcast: PodcastDB) {
        analytics.track(.itemSelected(
            itemId: podcast.postId,
            itemType: "podcast",
            position: viewModel.results.firstIndex(where: { $0.id == podcast.postId }) ?? 0
        ))
        podcastPlayerManager.loadPodcast(podcast, using: modelContext)
    }

    func handleLinkSelection(_ link: String) {
        analytics.track(.buttonTap(
            buttonId: AnalyticsConstants.ButtonID.searchResultSelected(type: "link", id: link).id,
            screen: AnalyticsConstants.Screen.search.name
        ))
        selectedLink = link
        showingWebView = true
    }
}

// MARK: - Analytics

private extension SearchView {
    func trackSearchCompletion(_ status: SearchStatus) {
        switch status {
        case .localResults, .done:
            analytics.track(.searchPerformed(
                query: viewModel.searchText,
                resultsCount: viewModel.results.count
            ))
        case .idle, .searching, .error:
            break
        }
    }

    func trackVideo(_ video: VideoDB?) {
        let button: AnalyticsConstants.ButtonID = if let video {
            .videoStarted(id: video.videoId)
        } else {
            .videoStopped
        }
        analytics.track(.buttonTap(
            buttonId: button.id,
            screen: AnalyticsConstants.Screen.search.name
        ))
    }

    func announceSearchStatus(_ status: SearchStatus) {
        let message: String
        switch status {
        case .searching:
            message = "Buscando..."
        case .done:
            if viewModel.results.isEmpty {
                message = "Nenhum resultado encontrado"
            } else {
                message = "\(viewModel.results.count) resultados encontrados"
            }
        case .error:
            message = "Erro na busca"
        case .idle, .localResults:
            return
        }
        UIAccessibility.post(notification: .announcement, argument: message)
    }
}

// MARK: - Details

private extension SearchView {
    @ViewBuilder
    var details: some View {
        if let selectedLink {
            MMWebView(url: selectedLink, dismissAction: { showingWebView = false })
                .toolbar {
                    ToolbarItem(placement: .automatic) {
                        shareView
                    }
                }
        }
    }

    @ViewBuilder
    var shareView: some View {
        if let selectedTitle,
           let selectedLink {
            ShareButton(
                title: selectedTitle,
                url: selectedLink
            )
        }
    }
}
