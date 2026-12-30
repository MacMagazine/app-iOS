import AnalyticsLibrary
import FeedLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import StorageLibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary

public struct PodcastView: View {
    @Environment(\.theme) private var theme: ThemeColor
    @Environment(PodcastPlayerManager.self) private var podcastPlayerManager
    @Environment(\.modelContext) private var modelContext
    @Environment(SessionState.self) private var sessionState
    @EnvironmentObject private var analytics: AnalyticsManager

    @State var viewModel: PodcastViewModel

    @Binding private var favorite: Bool
    @Binding var scrollPosition: ScrollPosition

    @State private var search: String = ""

    @Query private var podcasts: [PodcastDB]

    public init(
        storage: Database,
        favorite: Binding<Bool>,
        scrollPosition: Binding<ScrollPosition>
    ) {
        self.viewModel = PodcastViewModel(storage: storage)
        _favorite = favorite
        _scrollPosition = scrollPosition

        let favorite = favorite.wrappedValue
        let predicate = #Predicate<PodcastDB> {
            $0.favorite == favorite
        }
        _podcasts = Query(
            filter: favorite ? predicate : nil,
            sort: \PodcastDB.pubDate,
            order: .reverse,
            animation: .smooth
        )
    }

    public var body: some View {
        content
            .refreshable {
                if search.isEmpty {
                    analytics.track(.buttonTap(
                        buttonId: AnalyticsConstants.ButtonID.pullToRefresh("podcast").id,
                        screen: AnalyticsConstants.Screen.podcast.name
                    ))
                    try? await viewModel.getPodcasts()
                }
            }
            .onChange(of: sessionState.contentResetToken) {
                Task { await viewModel.reload() }
            }
            .task {
                if viewModel.status == .idle && !sessionState.hasFetchedPodcasts {
                    try? await viewModel.getPodcasts(status: .loading)
                    sessionState.hasFetchedPodcasts = true
                }
            }
            .onChange(of: podcastPlayerManager.isPlaying) { _, value in
                sessionState.isPlayingPodcasts = value
            }
    }
}
extension PodcastView {
    @ViewBuilder
    var content: some View {
        let retryAction: () -> Void = {
            Task {
                try? await viewModel.getPodcasts()
            }
        }

        CollectionView(
            title: "Podcast",
            status: viewModel.status,
            usesDensity: true,
            scrollPosition: $scrollPosition,
            favorite: favorite,
            isSearching: !search.isEmpty,
            quantity: search.isEmpty ? podcasts.count : 0,
            content: {
                PaginatedForEach(podcasts) { index, item in
                    AdaptivePodcastCardView(podcast: item.toCardContent(
                        using: modelContext,
                        analytics: analytics,
                        screen: nil
                    )) {
                        analytics.track(.buttonTap(
                            buttonId: AnalyticsConstants.ButtonID.podcastStarted(postId: Int(item.postId) ?? 0).id,
                            screen: AnalyticsConstants.Screen.podcast.name
                        ))

                        podcastPlayerManager.loadPodcast(item)
                        podcastPlayerManager.seek(to: item.current)
                    }
                    .onAppear {
                        if !favorite && search.isEmpty {
                            viewModel.loadMoreIfNeeded(index: index)
                        }
                    }
                }
            },
            retryAction: favorite ? nil : retryAction
        )
    }
}
