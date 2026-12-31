import FeedLibrary
import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import NewsLibrary
import PodcastLibrary
import SwiftData
import SwiftUI
import VideosLibrary

struct SearchResultsList: View {
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var analytics: AnalyticsManager

    @Query private var videoRecords: [VideoDB]

    let results: [SearchResult]
    let onSelectNews: (FeedDB) -> Void
    let onSelectPodcast: (PodcastDB) -> Void
    let onSelectLink: (String) -> Void

    var body: some View {
        let videoRecords = videoRecords.byVideoID

        ForEach(results) { result in
            resultCard(for: result, videoRecords: videoRecords)
        }
    }
}

// MARK: - Cards

private extension SearchResultsList {

    @ViewBuilder
    func resultCard(for result: SearchResult, videoRecords: [String: VideoDB]) -> some View {
        switch result.type {
        case .news:
            newsCard(for: result)
        case .podcast:
            podcastCard(for: result)
        case .video:
            if let video = result.video {
                AdaptiveVideoCard(video: video, record: videoRecords[video.id], screen: .search)
            }
        }
    }
}

// MARK: - Card Types

private extension SearchResultsList {

    @ViewBuilder
    func newsCard(for result: SearchResult) -> some View {
        if let feedDB = result.feedDB {
            let cardContent = feedDB.toCardContent(
                using: modelContext,
                analytics: analytics,
                screen: nil,
                style: feedDB.categories.toNewsCategory.mostRelevant.style
            )

            NewsCard(data: cardContent) {
                onSelectNews(feedDB)
            }
            .cardAccessibility(
                data: cardContent,
                hint: "Duplo toque para abrir a notícia."
            )
        }
    }

    @ViewBuilder
    func podcastCard(for result: SearchResult) -> some View {
        if let podcastDB = result.podcastDB {
            AdaptivePodcastCardView(
                podcast: podcastDB.toCardContent(
                    using: modelContext,
                    analytics: analytics,
                    screen: nil
                )
            ) {
                onSelectPodcast(podcastDB)
            }
        }
    }
}
