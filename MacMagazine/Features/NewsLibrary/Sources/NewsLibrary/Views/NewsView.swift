import FeedLibrary
import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SettingsLibrary
import SwiftData
import SwiftUI

// MARK: - News View

public struct NewsView<Filter: View>: View {

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.highlightPostRead) private var highlightPostRead

    @Environment(PushNotification.self) private var pushNotification
    @Environment(SettingsViewModel.self) private var settingsViewModel
    @Environment(SessionState.self) private var sessionState
    @EnvironmentObject private var analytics: AnalyticsManager

    // MARK: - Properties

    @State var viewModel: NewsViewModel

    @Binding private var favorite: Bool
    @Binding private var category: NewsCategory
    @Binding var scrollPosition: ScrollPosition
    @Binding var highlightsScrollPosition: ScrollPosition
    @State private var search: String = ""
    @State private var readingNews = false

    @Query private var allNews: [FeedDB]

    private let filters: Filter
    private let logger = AppLogger(category: "MacMagazineV5")

    // MARK: - Initialization

    public init(
        storage: Database,
        favorite: Binding<Bool>,
        category: Binding<NewsCategory>,
        filters: Filter,
        scrollPosition: Binding<ScrollPosition>,
        highlightsScrollPosition: Binding<ScrollPosition>
    ) {
        self.viewModel = NewsViewModel(storage: storage)
        self.filters = filters
        _favorite = favorite
        _category = category
        _scrollPosition = scrollPosition
        _highlightsScrollPosition = highlightsScrollPosition

        let isFavorite = favorite.wrappedValue

        // Use @Query predicate for the favorite filter (simple Bool field, SwiftData-safe)
        if isFavorite {
            let predicate = #Predicate<FeedDB> { $0.favorite == true }
            _allNews = Query(
                filter: predicate,
                sort: \FeedDB.pubDate,
                order: .reverse
            )
        } else {
            _allNews = Query(
                sort: \FeedDB.pubDate,
                order: .reverse
            )
        }
    }

    // MARK: - Body

    public var body: some View {
        content
            .contentRefreshable {
                if search.isEmpty {
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.pullToRefresh("news").id,
                        screen: AnalyticsConstants.Screen.news.name
                    ))
                    let oldHighlights = highlights
                    try? await viewModel.getNews()
                    if oldHighlights != highlights {
                        withAnimation {
                            scrollPosition.scrollTo(edge: .top)
                        }
                    }
                    withAnimation {
                        highlightsScrollPosition.scrollTo(edge: .leading)
                    }
                }
            }
            .onReceive(
                NotificationCenter.default.publisher(for: Notification.Name("didReceivePushNotification"))
            ) { notification in
                logger.debug(notification)

                Task {
                    try? await viewModel.getNews(status: .loading)
                }
            }
            .onChange(of: pushNotification.shouldReloadContent) { _, value in
                logger.debug(value)

                if value {
                    pushNotification.shouldReloadContent = false
                    Task {
                        try? await viewModel.getNews(status: .loading)
                    }
                }
            }
            .onChange(of: sessionState.contentResetToken) {
                Task { await viewModel.reload() }
            }
            .task {
                let shouldReloadContent = pushNotification.shouldReloadContent
                pushNotification.shouldReloadContent = false
                if viewModel.status == .idle && (!sessionState.hasFetchedFeed || shouldReloadContent) {
                    try? await viewModel.getNews(status: .loading)
                    sessionState.hasFetchedFeed = true
                }
            }
            .navigationDestination(isPresented: $readingNews) {
                newsDetailView
            }
    }
}

// MARK: - Content

extension NewsView {
    @ViewBuilder
    private var content: some View {
        let retryAction: () -> Void = {
            Task {
                try? await viewModel.getNews()
            }
        }

        // Filtering reads the categories of every stored post, so it happens once per update.
        let highlights = shownHighlights
        let news = news(excluding: highlights)

        CollectionViewWithHeader(
            title: category == .offers ? NewsCategory.offers.rawValue : "Notícias",
            status: viewModel.status,
            usesDensity: true,
            scrollPosition: $scrollPosition,
            favorite: favorite,
            isSearching: !search.isEmpty,
            // `FavoritesFooter` has its own empty message, below the filters, so the list must not add one above them.
            quantity: favorite ? max(news.count, 1) : (search.isEmpty ? news.count : 0),
            header: {
                filters
                if !highlights.isEmpty {
                    FeedHighlightsCarouselView(
                        highlights: highlights,
                        scrollPosition: $highlightsScrollPosition,
                        onTap: { post in
                            analytics.track(.buttonTap(
                                buttonId: AnalyticsConstants.ButtonID.highlightCardTapped(post.postId).id,
                                screen: AnalyticsConstants.Screen.news.name
                            ))
                            handleTap(post)
                        }
                    ).padding(.bottom, 8)
                }
            },
            content: {
                Section {
                    newsCards(news)
                } footer: {
                    favoritesFooter(news)
                }
            },
            retryAction: favorite ? nil : retryAction,
            onScrolling: { viewModel.isScrolling = $0 }
        )
    }

    // MARK: - News Cards

    @ViewBuilder
    private func newsCards(_ news: [FeedDB]) -> some View {
        PaginatedForEach(news) { index, item in
            let data = item.toCardContent(
                using: modelContext,
                analytics: analytics,
                screen: nil,
                style: category.style,
                aspectRatio: aspectRatio,
                titleLines: settingsViewModel.titleLines
            )

            NewsCard(data: data) {
                handleTap(item)
            }
            .cardAccessibility(
                data: data,
                labels: [.title, .dateWithTime, .author] + (highlightPostRead ? [.read] : []) + [.favorite],
                buttons: (highlightPostRead ? [.read] : []) + [.favorite, .share],
                hint: "Duplo toque para abrir a notícia."
            )
            .peekAndPop(
                item: item,
                open: handleTap,
                favorite: data.favoriteAction,
                read: highlightPostRead ? data.readAction : nil
            )
            .onAppear {
                if !favorite && search.isEmpty {
                    viewModel.loadMoreIfNeeded(index: index)
                }
            }
        }
    }
}

// MARK: - Favorites

extension NewsView {
    private var favoritesKind: FavoritesKind {
        switch category {
        case .all: .posts
        case .offers: .offers
        default: .categoryPosts
        }
    }

    @ViewBuilder
    private func favoritesFooter(_ news: [FeedDB]) -> some View {
        if favorite {
            FavoritesFooter(kind: favoritesKind, quantity: news.count) {
                analytics.track(.buttonTap(
                    buttonId: AnalyticsConstants.ButtonID.clearFavorites.id,
                    screen: AnalyticsConstants.Screen.news.name
                ))
                withAnimation {
                    FeedDB.clearFavorites(in: news, using: modelContext)
                }
            }
        }
    }
}

// MARK: - Actions

extension NewsView {
    private func handleTap(_ post: FeedDB) {
        analytics.track(.buttonTap(
            buttonId: AnalyticsConstants.ButtonID.newsStarted(postId: Int(post.postId) ?? 0).id,
            screen: AnalyticsConstants.Screen.news.name)
        )
        viewModel.selectedNews = post
        readingNews = true
    }
}

// MARK: - Details

extension NewsView {
    @ViewBuilder
    var newsDetailView: some View {
        MMWebView(url: viewModel.selectedNews?.link)
            .toolbar(favourite: favoriteView, share: shareView)
            .favoritePostCommand(isOn: viewModel.selectedNews?.favorite == true) {
                viewModel.selectedNews?.toCardContent(
                    using: modelContext,
                    analytics: analytics,
                    screen: nil,
                    style: category.style
                ).favoriteAction()
            }
            .task {
                viewModel.selectedNews?.markAsRead()
                try? modelContext.save()
            }
    }

    @ViewBuilder
    var favoriteView: some View {
        if let data = viewModel.selectedNews?.toCardContent(using: modelContext,
                                                            analytics: analytics,
                                                            screen: nil,
                                                            style: category.style) {
            FavoriteButton(
                favorite: data.favorite,
                action: data.favoriteAction
            )
            .minimumTouchTarget()
        }
    }

    @ViewBuilder
    var shareView: some View {
        if let title = viewModel.selectedNews?.title,
           let url = viewModel.selectedNews?.link {
            ShareButton(
                title: title,
                url: url
            )?
            .opticallyCentered()
            .minimumTouchTarget()
        }
    }
}

// MARK: - Computed Properties

extension NewsView {
    /// Number of highlights to show (30 for iPad, 10 for iPhone)
    private var highlightsLimit: Int {
        5
    }

    /// Filtered highlights from allNews
    private var highlights: [FeedDB] {
        allNews.highlights(limit: highlightsLimit)
    }

    /// Highlights of the carousel, which only shows up when not filtering and category is "all"
    private var shownHighlights: [FeedDB] {
        !favorite && category == .all ? highlights : []
    }

    /// Filtered news based on category, without the posts of the carousel
    private func news(excluding highlights: [FeedDB]) -> [FeedDB] {
        let posts = allNews.listed(in: category)
        guard !highlights.isEmpty else { return posts }
        let highlightIDs = Set(highlights.map(\.postId))
        return posts.filter { !highlightIDs.contains($0.postId) }
    }

    /// Aspect ratio of the image based on the category selected
    private var aspectRatio: CGFloat? {
        switch category {
        case .highlights: 16 / 9
        default: 2
        }
    }
}
