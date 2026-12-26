import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary
import YouTubeLibrary

struct FavoriteVideosView: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var analytics: AnalyticsManager

    @Bindable var api: YouTubeAPI
    @Binding var scrollPosition: ScrollPosition

    @State private var action: YouTubePlayerAction = .idle

    @Query(
        filter: #Predicate<VideoDB> { $0.favorite },
        sort: \VideoDB.pubDate,
        order: .reverse,
        animation: .smooth
    ) private var videos: [VideoDB]

    private let card: AdaptiveVideoCard

    init(
        card: AdaptiveVideoCard,
        api: YouTubeAPI,
        scrollPosition: Binding<ScrollPosition>
    ) {
        self.card = card
        self.api = api
        _scrollPosition = scrollPosition
    }

    var body: some View {
        CollectionView(
            title: "Vídeo",
            status: .done,
            scrollPosition: $scrollPosition,
            favorite: true,
            // `FavoritesFooter` has its own empty message, so the list must not add another.
            quantity: max(videos.count, 1),
            content: {
                Section {
                    videoCards
                } footer: {
                    favoritesFooter
                }
            }
        )
        .player(api: api, action: $action)
        .refreshable {
            try? await api.getVideos()
        }
    }
}

private extension FavoriteVideosView {
    var videoCards: some View {
        ForEach(videos) { video in
            VideoItemView(
                card: card,
                video: video,
                selectedVideo: $api.selectedVideo
            )
            .cardAccessibility(
                data: video,
                labels: card.accessibilityLabels,
                buttons: card.accessibilityButtons
            )
        }
    }

    var favoritesFooter: some View {
        FavoritesFooter(kind: .videos, quantity: videos.count) {
            analytics.track(.buttonTap(
                buttonId: AnalyticsConstants.ButtonID.clearFavorites.id,
                screen: AnalyticsConstants.Screen.videos.name
            ))
            VideoDB.clearFavorites(in: videos, using: modelContext)
        }
    }
}
