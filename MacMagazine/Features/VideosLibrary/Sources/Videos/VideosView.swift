import AnalyticsLibrary
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import SwiftUI
import UIComponentsLibrary

public struct VideosView: View {
    @Environment(SessionState.self) private var sessionState
    @Environment(VideoCatalog.self) private var catalog
    @Environment(VideoPlayer.self) private var player
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject private var analytics: AnalyticsManager

    @Query private var records: [VideoDB]
    @Binding private var scrollPosition: ScrollPosition
    private let favorite: Bool

    public init(
        favorite: Bool,
        scrollPosition: Binding<ScrollPosition>
    ) {
        self.favorite = favorite
        _scrollPosition = scrollPosition
    }

    public var body: some View {
        Group {
            if favorite {
                favorites
            } else {
                everything
            }
        }
        .contentRefreshable { await refresh() }
        .onAppear { player.prepare() }
        .task { await catalog.load() }
        .onChange(of: sessionState.contentResetToken) {
            Task { await catalog.reset() }
        }
    }
}

private extension VideosView {
    var everything: some View {
        let records = records.byVideoID

        return CollectionView(
            title: "Vídeo",
            status: catalog.listStatus,
            scrollPosition: $scrollPosition,
            quantity: catalog.videos.count,
            content: {
                ForEach(catalog.videos) { video in
                    AdaptiveVideoCard(video: video, record: records[video.id], screen: .videos)
                }
            },
            retryAction: { Task { await refresh() } }
        )
    }

    var favorites: some View {
        let records = records.byVideoID
        let videos = catalog.favorites(in: records)

        return CollectionView(
            title: "Vídeo",
            status: .done,
            scrollPosition: $scrollPosition,
            favorite: true,
            // `FavoritesFooter` has its own empty message, so the list must not add another.
            quantity: max(videos.count, 1),
            content: {
                Section {
                    ForEach(videos) { video in
                        AdaptiveVideoCard(video: video, record: records[video.id], screen: .videos)
                    }
                } footer: {
                    FavoritesFooter(kind: .videos, quantity: videos.count) {
                        clear(videos.compactMap { records[$0.id] })
                    }
                }
            }
        )
        .animation(.smooth, value: videos.map(\.id))
    }

    func refresh() async {
        await catalog.refresh()
        VideoThumbnailRefresher.shared.recheck()
    }

    func clear(_ favorites: [VideoDB]) {
        analytics.track(.buttonTap(
            buttonId: AnalyticsConstants.ButtonID.clearFavorites.id,
            screen: AnalyticsConstants.Screen.videos.name
        ))
        VideoDB.clearFavorites(in: favorites, using: modelContext)
    }
}

extension VideoCatalog {
    /// Updating or failing to update doesn't matter to who already has a list to see.
    var listStatus: APIStatus {
        guard videos.isEmpty else { return .done }
        return switch status {
        case .idle, .loading: .loading
        case .done, .failed: .done
        }
    }

    /// Videos that were deleted or made private are left out, but stay saved in case they come back.
    func favorites(in records: [String: VideoDB]) -> [Video] {
        records.values
            .filter(\.favorite)
            .compactMap { video(withID: $0.videoId) ?? (videos.isEmpty ? $0.video : nil) }
            .sorted { $0.pubDate > $1.pubDate }
    }
}
