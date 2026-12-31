import MacMagazineAnalytics
import MacMagazineLibrary
import MacMagazineUILibrary
import SwiftData
import SwiftUI

/// Card of a video, which opens it when tapped.
public struct AdaptiveVideoCard: View {
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.modelContext) private var modelContext
    @Environment(VideoPlayer.self) private var player
    @EnvironmentObject private var analytics: AnalyticsManager
    @State private var activations = 0

    private let video: Video
    private let record: VideoDB?
    private let screen: AnalyticsConstants.Screen

    private var refresher: VideoThumbnailRefresher { .shared }
    private var artwork: URL? { URL(string: video.artworkURL) }

    public init(
        video: Video,
        record: VideoDB?,
        screen: AnalyticsConstants.Screen
    ) {
        self.video = video
        self.record = record
        self.screen = screen
    }

    public var body: some View {
        let content = video.toCardContent(
            record: record,
            using: modelContext,
            analytics: analytics
        )

        Button {
            player.play(video, from: screen)
        } label: {
            // Outside the button, this would replace the identity that the list gives to each card.
            card(content)
                .id(refresher.version(of: artwork))
        }
        .cardAccessibility(
            data: content,
            labels: [.title, .date, .duration, .favorite],
            buttons: [.favorite, .share],
            hint: "Duplo toque para reproduzir o vídeo."
        )
        .task(id: ThumbnailCheck(generation: refresher.generation, activations: activations)) {
            guard let artwork else { return }
            await refresher.refresh(artwork)
        }
        // `scenePhase` reads as background here even with the app open.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
            activations += 1
        }
    }
}

private extension AdaptiveVideoCard {
    struct ThumbnailCheck: Equatable {
        let generation: Int
        let activations: Int
    }

    @ViewBuilder
    func card(_ content: CardContent) -> some View {
        if dynamicTypeSize.usesPrimaryCardLayout {
            GlassCardView(data: content)
                .draggablePost(content)
        } else {
            StackedCardView(data: content)
        }
    }
}
